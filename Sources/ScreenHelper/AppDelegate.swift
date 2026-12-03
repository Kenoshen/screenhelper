import AppKit
import Sparkle

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let overlay = OverlayController()
    private var hotKey: HotKey?
    private var statusItem: StatusItemController?
    // Checks the appcast named by SUFeedURL in Info.plist on a daily schedule.
    private let updater = SPUStandardUpdaterController(
        startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Carbon virtual key 2 is "D"; ⌃⌥⌘D.
        let hotKey = HotKey(keyCode: 2, modifiers: HotKey.control | HotKey.option | HotKey.command) { [overlay] in
            overlay.toggle()
        }
        self.hotKey = hotKey
        statusItem = StatusItemController(
            hotKeyAvailable: hotKey != nil,
            updater: updater,
            openOverlays: { [overlay] in overlay.open() })

        // After launch finishes, so the menu bar icon is already showing.
        DispatchQueue.main.async { Welcome.showIfFirstLaunch() }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
