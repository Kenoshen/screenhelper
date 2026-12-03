import Foundation

/// Remembers the last applied role order for a set of displays.
public struct SavedLayoutStore {
    public static let defaultsKey = "savedLayouts"

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Sorted persistent keys joined with `|`.
    public static func setKey(for persistentKeys: [String]) -> String {
        persistentKeys.sorted().joined(separator: "|")
    }

    /// Persistent keys in role order for exactly this set of displays, if saved.
    public func load(forKeys persistentKeys: [String]) -> [String]? {
        let all = defaults.dictionary(forKey: Self.defaultsKey) as? [String: [String]]
        return all?[Self.setKey(for: persistentKeys)]
    }

    /// Saves `roleOrder` (persistent keys, Main first), replacing any previous entry for the set.
    public func save(roleOrder: [String]) {
        var all = defaults.dictionary(forKey: Self.defaultsKey) as? [String: [String]] ?? [:]
        all[Self.setKey(for: roleOrder)] = roleOrder
        defaults.set(all, forKey: Self.defaultsKey)
    }
}
