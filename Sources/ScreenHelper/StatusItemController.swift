import AppKit
import Sparkle

final class StatusItemController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let openOverlays: () -> Void
    private let loginItem = NSMenuItem(title: "Launch at Login", action: nil, keyEquivalent: "")

    init(hotKeyAvailable: Bool, updater: SPUStandardUpdaterController, openOverlays: @escaping () -> Void) {
        self.openOverlays = openOverlays
        super.init()

        statusItem.button?.image = NSImage(
            systemSymbolName: "display.2", accessibilityDescription: "ScreenHelper")

        let menu = NSMenu()
        menu.delegate = self

        let fix = NSMenuItem(title: "Fix Displays…", action: #selector(fixDisplays), keyEquivalent: "d")
        fix.keyEquivalentModifierMask = [.control, .option, .command]
        fix.target = self
        menu.addItem(fix)

        if !hotKeyAvailable {
            let note = NSMenuItem(
                title: "Shortcut ⌃⌥⌘D unavailable (used by another app)", action: nil, keyEquivalent: "")
            note.isEnabled = false
            menu.addItem(note)
        }

        menu.addItem(.separator())
        loginItem.action = #selector(toggleLoginItem)
        loginItem.target = self
        loginItem.state = LoginItem.isEnabled ? .on : .off
        menu.addItem(loginItem)

        // Sparkle validates this item (disabled while a check is in progress).
        let updates = NSMenuItem(
            title: "Check for Updates…",
            action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)),
            keyEquivalent: "")
        updates.target = updater
        menu.addItem(updates)

        menu.addItem(.separator())
        let quit = NSMenuItem(title: "Quit ScreenHelper", action: #selector(quit), keyEquivalent: "")
        quit.target = self
        menu.addItem(quit)

        statusItem.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        loginItem.state = LoginItem.isEnabled ? .on : .off
    }

    @objc private func fixDisplays() {
        openOverlays()
    }

    @objc private func toggleLoginItem() {
        do {
            try LoginItem.setEnabled(!LoginItem.isEnabled)
        } catch {
            NSApp.activate(ignoringOtherApps: true)
            let alert = NSAlert()
            alert.messageText = "Couldn't change Launch at Login"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
        loginItem.state = LoginItem.isEnabled ? .on : .off
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
