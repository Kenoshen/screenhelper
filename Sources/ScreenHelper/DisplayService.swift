import AppKit
import CoreGraphics
import ScreenHelperCore

struct DisplayError: Error {
    let reason: String
}

/// CoreGraphics side: enumerate online displays, apply a layout, observe reconfiguration.
final class DisplayService {
    private var onReconfigure: (() -> Void)?

    /// Every online display, including mirror members that have no `NSScreen`.
    func currentDisplays() -> [DisplayInfo] {
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(0, nil, &count) == .success, count > 0 else { return [] }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetOnlineDisplayList(count, &ids, &count) == .success else { return [] }
        ids = Array(ids.prefix(Int(count)))

        var screenNames: [CGDirectDisplayID: String] = [:]
        for screen in NSScreen.screens {
            if let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber {
                screenNames[number.uint32Value] = screen.localizedName
            }
        }

        let mainID = CGMainDisplayID()
        return ids.map { id in
            let bounds = CGDisplayBounds(id)
            let mode = CGDisplayCopyDisplayMode(id)
            let builtin = CGDisplayIsBuiltin(id) != 0
            let mirror = CGDisplayMirrorsDisplay(id)
            return DisplayInfo(
                id: id,
                baseName: screenNames[id] ?? (builtin ? "Built-in Display" : "Display"),
                widthPoints: mode?.width ?? Int(bounds.width),
                heightPoints: mode?.height ?? Int(bounds.height),
                pixelWidth: mode?.pixelWidth ?? Int(CGDisplayPixelsWide(id)),
                pixelHeight: mode?.pixelHeight ?? Int(CGDisplayPixelsHigh(id)),
                originX: Int(bounds.origin.x),
                originY: Int(bounds.origin.y),
                isMain: id == mainID,
                isBuiltin: builtin,
                mirrorOf: mirror == kCGNullDirectDisplay ? nil : mirror,
                persistentKey: "\(CGDisplayVendorNumber(id))-\(CGDisplayModelNumber(id))-\(CGDisplaySerialNumber(id))")
        }
    }

    /// Turns mirroring off for `allIDs` and sets `origins`, in one permanent transaction.
    func apply(allIDs: [UInt32], origins: [PlannedOrigin]) -> Result<Void, DisplayError> {
        var config: CGDisplayConfigRef?
        let begin = CGBeginDisplayConfiguration(&config)
        guard begin == .success, let config else { return .failure(DisplayError(reason: "\(begin.rawValue)")) }

        func fail(_ error: CGError) -> Result<Void, DisplayError> {
            CGCancelDisplayConfiguration(config)
            return .failure(DisplayError(reason: "\(error.rawValue)"))
        }

        for id in allIDs {
            let r = CGConfigureDisplayMirrorOfDisplay(config, id, kCGNullDirectDisplay)
            if r != .success { return fail(r) }
        }
        for o in origins {
            let r = CGConfigureDisplayOrigin(config, o.id, Int32(o.x), Int32(o.y))
            if r != .success { return fail(r) }
        }
        // Complete consumes the config even when it fails, so don't cancel it afterwards.
        let done = CGCompleteDisplayConfiguration(config, .permanently)
        if done != .success { return .failure(DisplayError(reason: "\(done.rawValue)")) }
        return .success(())
    }

    /// Calls `handler` (on the main thread) whenever the display configuration changes.
    func startObserving(_ handler: @escaping () -> Void) {
        stopObserving()
        onReconfigure = handler
        CGDisplayRegisterReconfigurationCallback(
            displayReconfigurationCallback, Unmanaged.passUnretained(self).toOpaque())
    }

    func stopObserving() {
        guard onReconfigure != nil else { return }
        CGDisplayRemoveReconfigurationCallback(
            displayReconfigurationCallback, Unmanaged.passUnretained(self).toOpaque())
        onReconfigure = nil
    }

    fileprivate func reconfigured() {
        onReconfigure?()
    }
}

private func displayReconfigurationCallback(
    _ display: CGDirectDisplayID, _ flags: CGDisplayChangeSummaryFlags, _ userInfo: UnsafeMutableRawPointer?
) {
    guard let userInfo, !flags.contains(.beginConfigurationFlag) else { return }
    let service = Unmanaged<DisplayService>.fromOpaque(userInfo).takeUnretainedValue()
    DispatchQueue.main.async { service.reconfigured() }
}
