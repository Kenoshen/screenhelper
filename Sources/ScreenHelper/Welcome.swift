import AppKit

/// One-time welcome shown on first launch: explains where the app lives (it has
/// no Dock icon) and offers to open it at login.
enum Welcome {
    private static let shownKey = "hasShownWelcome"

    static func showIfFirstLaunch() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: shownKey) else { return }
        defaults.set(true, forKey: shownKey)

        // Already set up (for example, enabled from the menu in an earlier version).
        guard !LoginItem.isEnabled else { return }

        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "ScreenHelper is in your menu bar"
        alert.informativeText = """
            Press ⌃⌥⌘D, or click the ScreenHelper icon in the menu bar, whenever \
            the wrong screen ends up as the main display.

            Open ScreenHelper automatically when you log in, so the shortcut is always ready?
            """
        alert.addButton(withTitle: "Launch at Login")
        alert.addButton(withTitle: "Not Now")
        guard alert.runModal() == .alertFirstButtonReturn else { return }

        do {
            try LoginItem.setEnabled(true)
        } catch {
            let failure = NSAlert()
            failure.messageText = "Couldn't turn on Launch at Login"
            failure.informativeText = """
                \(error.localizedDescription)

                You can try again later from the ScreenHelper menu: Launch at Login.
                """
            failure.runModal()
        }
    }
}
