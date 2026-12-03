import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let overlay = OverlayController()
    private var hotKey: HotKey?
    private var statusItem: StatusItemController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Carbon virtual key 2 is "D"; ⌃⌥⌘D.
        let hotKey = HotKey(keyCode: 2, modifiers: HotKey.control | HotKey.option | HotKey.command) { [overlay] in
            overlay.toggle()
        }
        self.hotKey = hotKey
        statusItem = StatusItemController(
            hotKeyAvailable: hotKey != nil,
            openOverlays: { [overlay] in overlay.open() })
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
