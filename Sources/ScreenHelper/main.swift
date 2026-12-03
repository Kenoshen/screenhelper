import AppKit
import ScreenHelperCore

// Only one copy may run: two copies would both register the hotkey and each
// open its own set of overlays. Match on executable name so this also works
// for `swift run` builds, which have no bundle identifier.
let running = NSWorkspace.shared.runningApplications.map {
    RunningProcess(pid: $0.processIdentifier, executableName: $0.executableURL?.lastPathComponent)
}
if SingleInstance.anotherInstanceRunning(
    selfPID: ProcessInfo.processInfo.processIdentifier,
    executableName: "ScreenHelper",
    among: running
) {
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
