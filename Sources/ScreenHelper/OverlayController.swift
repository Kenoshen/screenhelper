import AppKit
import ScreenHelperCore

/// Owns the overlay panels (one per screen), the key monitor, and the apply flow.
final class OverlayController {
    private let service = DisplayService()
    private let store = SavedLayoutStore()
    private var state: FixerState?
    private var panels: [OverlayPanel] = []
    private var keyMonitor: Any?
    private var screenObserver: NSObjectProtocol?
    private var previousApp: NSRunningApplication?

    private var debounce: DispatchWorkItem?
    private var applyFallback: DispatchWorkItem?
    private var applying = false
    private var pendingMainKey: String?

    private let debounceDelay: TimeInterval = 0.3
    private let applyTimeout: TimeInterval = 3

    var isOpen: Bool { state != nil }

    func toggle() {
        isOpen ? close() : open()
    }

    func open() {
        guard !isOpen else { return }

        let front = NSWorkspace.shared.frontmostApplication
        previousApp = front?.processIdentifier == ProcessInfo.processInfo.processIdentifier ? nil : front

        let model = FixerModel(rawDisplays: service.currentDisplays(), store: store)
        let state = FixerState(model: model)
        state.onApply = { [weak self] in self?.apply() }
        // Deferred: a click on ✕ or Close runs inside the hosting view that close() tears down.
        state.onClose = { [weak self] in DispatchQueue.main.async { self?.close() } }
        self.state = state

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handleKey(event)
            return nil  // swallow everything while the overlays are open
        }
        service.startObserving { [weak self] in self?.scheduleRefresh() }
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.scheduleRefresh() }

        NSApp.activate(ignoringOtherApps: true)
        rebuildPanels()
    }

    func close() {
        guard isOpen else { return }
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        screenObserver = nil
        service.stopObserving()
        debounce?.cancel()
        debounce = nil
        applyFallback?.cancel()
        applyFallback = nil
        applying = false
        pendingMainKey = nil
        destroyPanels()
        state = nil

        if let app = previousApp, !app.isTerminated {
            if #available(macOS 14, *) {
                app.activate()
            } else {
                app.activate(options: [])
            }
        } else {
            NSApp.hide(nil)
        }
        previousApp = nil
    }

    // MARK: Panels

    private func destroyPanels() {
        for panel in panels {
            panel.orderOut(nil)
            panel.contentView = nil
            panel.close()
        }
        panels.removeAll()
    }

    private func rebuildPanels() {
        guard let state else { return }
        destroyPanels()

        let mouse = NSEvent.mouseLocation
        var keyPanel: OverlayPanel?
        for screen in NSScreen.screens {
            guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
            else { continue }
            let id = number.uint32Value
            let mirrors = state.model.displays.filter { $0.mirrorOf == id }.map(\.id)
            let panel = OverlayPanel(screen: screen)
            panel.contentView = FirstMouseHostingView(
                rootView: OverlayView(screenDisplayIDs: [id] + mirrors, state: state))
            panel.orderFrontRegardless()
            panels.append(panel)
            if keyPanel == nil, NSMouseInRect(mouse, screen.frame, false) { keyPanel = panel }
        }
        (keyPanel ?? panels.first)?.makeKey()
    }

    // MARK: Keyboard

    private func handleKey(_ event: NSEvent) {
        guard let state else { return }
        let mods = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if mods.contains([.control, .option, .command]) && event.keyCode == 2 {
            state.send(.close)
            return
        }
        switch event.keyCode {
        case 126: state.send(.moveHighlight(-1))
        case 125: state.send(.moveHighlight(1))
        case 123: state.send(.stepRole(-1))
        case 124: state.send(.stepRole(1))
        case 36, 76: state.send(.apply)
        case 53: state.send(.close)
        default:
            guard !mods.contains(.command), let ch = event.charactersIgnoringModifiers?.lowercased().first
            else { return }
            if ch == "m" {
                state.send(.setRole(1))
            } else if let digit = ch.wholeNumberValue, ch.isASCII, digit >= 1 {
                state.send(.setRole(digit))
            } else if ch.isASCII, ch.isLetter {
                state.send(.highlightLetter(ch))
            }
        }
    }

    // MARK: Refresh and apply

    private func scheduleRefresh() {
        guard isOpen else { return }
        debounce?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.refreshNow() }
        debounce = work
        DispatchQueue.main.asyncAfter(deadline: .now() + debounceDelay, execute: work)
    }

    private func refreshNow() {
        guard let state else { return }
        debounce = nil
        if applying {
            finishApply()
            return
        }
        state.model.refresh(rawDisplays: service.currentDisplays())
        rebuildPanels()
    }

    private func apply() {
        guard let state, !applying else { return }
        let model = state.model
        let ordered = model.displaysInRoleOrder
        let origins = LayoutPlanner.plan(ordered.map { (id: $0.id, width: $0.widthPoints) })
        state.model.banner = .applying

        switch service.apply(allIDs: model.displays.map(\.id), origins: origins) {
        case let .failure(error):
            state.model.banner = .failure(error.reason)
        case .success:
            store.save(roleOrder: model.roleOrder)
            applying = true
            pendingMainKey = model.roleOrder.first
            let work = DispatchWorkItem { [weak self] in self?.finishApply() }
            applyFallback = work
            DispatchQueue.main.asyncAfter(deadline: .now() + applyTimeout, execute: work)
        }
    }

    private func finishApply() {
        guard let state, applying else { return }
        applying = false
        applyFallback?.cancel()
        applyFallback = nil
        debounce?.cancel()
        debounce = nil

        state.model.refresh(rawDisplays: service.currentDisplays())
        let intended = pendingMainKey.flatMap { state.model.display(forKey: $0) }
        pendingMainKey = nil
        if let intended, intended.isMain {
            state.model.banner = .applied(letter: intended.letter, name: intended.name)
        } else {
            let letter = intended.map { String($0.letter) } ?? "the chosen display"
            state.model.banner = .failure("macOS did not make \(letter) the main display.")
        }
        rebuildPanels()
    }
}
