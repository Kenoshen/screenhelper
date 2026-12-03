import Foundation

public enum FixerAction: Equatable {
    /// Move the highlight by this many rows (clamped, no wrap).
    case moveHighlight(Int)
    case highlightLetter(Character)
    /// Give the highlighted display this 1-based role (1 = Main).
    case setRole(Int)
    /// -1 moves the highlighted display toward Main, +1 away from it.
    case stepRole(Int)
    case apply
    case close
}

public enum FixerBanner: Equatable {
    case none
    case savedLayout
    case applying
    case applied(letter: Character, name: String)
    case failure(String)

    public var text: String? {
        switch self {
        case .none: return nil
        case .savedLayout:
            return "Loaded the layout you last applied for these displays. Press Return to apply it."
        case .applying: return "Applying…"
        case let .applied(letter, name): return "Applied. Main display is now \(letter) – \(name)."
        case let .failure(reason): return "Couldn't change the display layout: \(reason)"
        }
    }

    public var isError: Bool {
        if case .failure = self { return true }
        return false
    }
}

/// Shared state of the fixer: displays, role assignment (always a permutation), highlight, banner.
public struct FixerModel: Equatable {
    /// In letter order.
    public private(set) var displays: [DisplayInfo]
    /// Persistent keys in role order; index 0 is Main.
    public private(set) var roleOrder: [String]
    public private(set) var highlightKey: String
    public var banner: FixerBanner

    /// Starts from the saved layout for exactly this set of displays, else the current arrangement.
    public init(rawDisplays: [DisplayInfo], store: SavedLayoutStore? = nil) {
        let displays = DisplayOrdering.prepare(rawDisplays)
        self.displays = displays
        let keys = displays.map(\.persistentKey)
        if let saved = store?.load(forKeys: keys), Set(saved) == Set(keys), saved.count == keys.count {
            roleOrder = saved
            banner = .savedLayout
        } else {
            roleOrder = keys
            banner = .none
        }
        highlightKey = keys.first ?? ""
    }

    // MARK: Queries

    public func display(forKey key: String) -> DisplayInfo? {
        displays.first { $0.persistentKey == key }
    }

    public func display(forID id: UInt32) -> DisplayInfo? {
        displays.first { $0.id == id }
    }

    public var highlightIndex: Int {
        displays.firstIndex { $0.persistentKey == highlightKey } ?? 0
    }

    /// 1-based role of a display (1 = Main).
    public func role(forKey key: String) -> Int {
        (roleOrder.firstIndex(of: key) ?? 0) + 1
    }

    public static func roleLabel(_ role: Int) -> String {
        role == 1 ? "Main" : String(role)
    }

    /// Displays from Main onward.
    public var displaysInRoleOrder: [DisplayInfo] {
        roleOrder.compactMap { display(forKey: $0) }
    }

    /// Status parts: `Currently main`, `Built-in`, `Mirroring B`, `Mirrored on C`.
    public func statusLine(for display: DisplayInfo) -> String {
        var parts: [String] = []
        if display.isMain { parts.append("Currently main") }
        if display.isBuiltin { parts.append("Built-in") }
        if let master = display.mirrorOf, let m = self.display(forID: master) {
            parts.append("Mirroring \(m.letter)")
        }
        let members = displays.filter { $0.mirrorOf == display.id }.map { String($0.letter) }
        if !members.isEmpty { parts.append("Mirrored on \(members.joined(separator: ", "))") }
        return parts.joined(separator: " · ")
    }

    // MARK: Reducer

    public mutating func reduce(_ action: FixerAction) {
        switch action {
        case let .moveHighlight(delta):
            guard !displays.isEmpty else { return }
            let i = min(max(highlightIndex + delta, 0), displays.count - 1)
            highlightKey = displays[i].persistentKey
        case let .highlightLetter(letter):
            let upper = Character(letter.uppercased())
            if let d = displays.first(where: { $0.letter == upper }) {
                highlightKey = d.persistentKey
            }
        case let .setRole(role):
            guard role >= 1, role <= roleOrder.count else { return }
            moveHighlighted(toIndex: role - 1)
        case let .stepRole(delta):
            guard let i = roleOrder.firstIndex(of: highlightKey) else { return }
            let target = min(max(i + delta, 0), roleOrder.count - 1)
            moveHighlighted(toIndex: target)
        case .apply, .close:
            break // handled by the controller
        }
    }

    /// Swaps the highlighted display with whichever display holds the target role.
    private mutating func moveHighlighted(toIndex target: Int) {
        guard let i = roleOrder.firstIndex(of: highlightKey), i != target else { return }
        roleOrder.swapAt(i, target)
        if banner == .savedLayout { banner = .none }
    }

    /// Refreshes the display list. Roles carry over by persistent key; new displays take the
    /// free roles in letter order; the highlight stays on the same display if it's still there.
    public mutating func refresh(rawDisplays: [DisplayInfo]) {
        let new = DisplayOrdering.prepare(rawDisplays)
        let present = Set(new.map(\.persistentKey))
        var order = roleOrder.filter { present.contains($0) }
        let kept = Set(order)
        order += new.map(\.persistentKey).filter { !kept.contains($0) }
        displays = new
        roleOrder = order
        if !present.contains(highlightKey) { highlightKey = new.first?.persistentKey ?? "" }
    }
}
