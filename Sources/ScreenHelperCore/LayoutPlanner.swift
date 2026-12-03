import Foundation

public struct PlannedOrigin: Equatable {
    public var id: UInt32
    public var x: Int
    public var y: Int

    public init(id: UInt32, x: Int, y: Int) {
        self.id = id
        self.x = x
        self.y = y
    }
}

public enum LayoutPlanner {
    /// Main at (0,0), then each next role to the right of the previous one, tops aligned at y=0.
    /// `roleOrder` lists displays (id and width in points) from Main onward.
    public static func plan(_ roleOrder: [(id: UInt32, width: Int)]) -> [PlannedOrigin] {
        var x = 0
        var result: [PlannedOrigin] = []
        result.reserveCapacity(roleOrder.count)
        for item in roleOrder {
            result.append(PlannedOrigin(id: item.id, x: x, y: 0))
            x += item.width
        }
        return result
    }
}
