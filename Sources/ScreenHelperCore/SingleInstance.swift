/// Decides whether another copy of the app is already running.
public struct RunningProcess: Equatable {
    public let pid: Int32
    public let executableName: String?

    public init(pid: Int32, executableName: String?) {
        self.pid = pid
        self.executableName = executableName
    }
}

public enum SingleInstance {
    /// True if a process other than `selfPID` runs the same executable name.
    public static func anotherInstanceRunning(
        selfPID: Int32, executableName: String, among processes: [RunningProcess]
    ) -> Bool {
        processes.contains { $0.pid != selfPID && $0.executableName == executableName }
    }
}
