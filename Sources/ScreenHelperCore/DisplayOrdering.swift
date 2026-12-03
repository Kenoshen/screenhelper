import Foundation

public enum DisplayOrdering {
    /// A–Z without M, which is reserved for the Main role.
    public static let letters: [Character] = Array("ABCDEFGHIJKLNOPQRSTUVWXYZ")

    /// De-duplicates persistent keys, assigns letters and returns the displays in letter order.
    /// Order: current main first, then origin x, origin y, display ID.
    public static func prepare(_ raw: [DisplayInfo]) -> [DisplayInfo] {
        var displays = deduplicateKeys(raw)
        displays.sort { a, b in
            if a.isMain != b.isMain { return a.isMain }
            if a.originX != b.originX { return a.originX < b.originX }
            if a.originY != b.originY { return a.originY < b.originY }
            return a.id < b.id
        }
        for i in displays.indices {
            displays[i].letter = i < letters.count ? letters[i] : "?"
        }
        return displays
    }

    /// The second display (by display ID) with a given key gets `#2`, the third `#3`, and so on.
    public static func deduplicateKeys(_ raw: [DisplayInfo]) -> [DisplayInfo] {
        var result = raw
        var seen: [String: Int] = [:]
        for i in result.indices.sorted(by: { result[$0].id < result[$1].id }) {
            let key = result[i].persistentKey
            let count = (seen[key] ?? 0) + 1
            seen[key] = count
            if count > 1 { result[i].persistentKey = "\(key)#\(count)" }
        }
        return result
    }
}
