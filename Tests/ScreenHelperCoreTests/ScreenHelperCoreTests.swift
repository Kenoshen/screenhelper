import XCTest
@testable import ScreenHelperCore

private func display(
    _ id: UInt32, x: Int = 0, y: Int = 0, width: Int = 1920, main: Bool = false,
    key: String? = nil, mirrorOf: UInt32? = nil
) -> DisplayInfo {
    DisplayInfo(
        id: id, baseName: "Display", widthPoints: width, heightPoints: 1080,
        originX: x, originY: y, isMain: main, mirrorOf: mirrorOf,
        persistentKey: key ?? "k\(id)")
}

/// Main projector at (0,0), TV left, computer monitor right: letters A, B, C.
private func threeDisplays() -> [DisplayInfo] {
    [display(30, x: 1920), display(10, x: 0, main: true), display(20, x: -1920)]
}

private func freshDefaults() -> (UserDefaults, String) {
    let name = "ScreenHelperTests-\(UUID().uuidString)"
    return (UserDefaults(suiteName: name)!, name)
}

final class DisplayOrderingTests: XCTestCase {
    func testMainFirstThenXThenYThenID() {
        let raw = [
            display(5, x: 100, y: 50), display(4, x: 100, y: 0), display(3, x: 100, y: 0),
            display(2, x: -50), display(1, x: 0, main: true),
        ]
        let ordered = DisplayOrdering.prepare(raw)
        XCTAssertEqual(ordered.map(\.id), [1, 2, 3, 4, 5])
        XCTAssertEqual(String(ordered.map(\.letter)), "ABCDE")
    }

    func testThreeDisplayExample() {
        let ordered = DisplayOrdering.prepare(threeDisplays())
        XCTAssertEqual(ordered.map(\.id), [10, 20, 30])
    }

    func testLetterMIsSkipped() {
        let raw = (1...14).map { display(UInt32($0), x: $0, main: $0 == 1) }
        let ordered = DisplayOrdering.prepare(raw)
        XCTAssertEqual(String(ordered.map(\.letter)), "ABCDEFGHIJKLNO")
        XCTAssertFalse(DisplayOrdering.letters.contains("M"))
    }

    func testPersistentKeyDeduplication() {
        let raw = [
            display(9, key: "1-2-3"), display(3, key: "1-2-3"), display(6, key: "1-2-3"),
            display(4, key: "other"),
        ]
        let byID = Dictionary(uniqueKeysWithValues: DisplayOrdering.deduplicateKeys(raw).map { ($0.id, $0.persistentKey) })
        XCTAssertEqual(byID[3], "1-2-3")
        XCTAssertEqual(byID[6], "1-2-3#2")
        XCTAssertEqual(byID[9], "1-2-3#3")
        XCTAssertEqual(byID[4], "other")
    }
}

final class FixerModelTests: XCTestCase {
    private func model() -> FixerModel { FixerModel(rawDisplays: threeDisplays()) }

    func testStartFromCurrentArrangement() {
        let m = model()
        XCTAssertEqual(m.roleOrder, ["k10", "k20", "k30"])
        XCTAssertEqual(m.banner, .none)
        XCTAssertEqual(m.highlightKey, "k10")
    }

    func testSetRoleSwaps() {
        var m = model()
        m.reduce(.highlightLetter("C"))
        m.reduce(.setRole(1))
        // C=Main, B=2, A=3
        XCTAssertEqual(m.roleOrder, ["k30", "k20", "k10"])
    }

    func testDigitLargerThanDisplayCountIgnored() {
        var m = model()
        m.reduce(.setRole(4))
        m.reduce(.setRole(9))
        m.reduce(.setRole(0))
        XCTAssertEqual(m.roleOrder, ["k10", "k20", "k30"])
    }

    func testStepRoleStopsAtEnds() {
        var m = model()
        m.reduce(.stepRole(-1))
        XCTAssertEqual(m.roleOrder, ["k10", "k20", "k30"])
        m.reduce(.stepRole(1))
        m.reduce(.stepRole(1))
        m.reduce(.stepRole(1))
        XCTAssertEqual(m.roleOrder, ["k20", "k30", "k10"])
    }

    func testHighlightMovesStopsAndSelectsByLetter() {
        var m = model()
        m.reduce(.moveHighlight(-1))
        XCTAssertEqual(m.highlightKey, "k10")
        m.reduce(.moveHighlight(1))
        m.reduce(.moveHighlight(1))
        m.reduce(.moveHighlight(1))
        XCTAssertEqual(m.highlightKey, "k30")
        m.reduce(.highlightLetter("b"))
        XCTAssertEqual(m.highlightKey, "k20")
        m.reduce(.highlightLetter("Z"))
        m.reduce(.highlightLetter("M"))
        XCTAssertEqual(m.highlightKey, "k20")
    }

    func testStartFromSavedLayout() {
        let (defaults, name) = freshDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let store = SavedLayoutStore(defaults: defaults)
        store.save(roleOrder: ["k30", "k10", "k20"])
        let m = FixerModel(rawDisplays: threeDisplays(), store: store)
        XCTAssertEqual(m.roleOrder, ["k30", "k10", "k20"])
        XCTAssertEqual(m.banner, .savedLayout)

        // A different set of displays does not match.
        let other = FixerModel(rawDisplays: [display(1, main: true), display(2, x: 10)], store: store)
        XCTAssertEqual(other.roleOrder, ["k1", "k2"])
        XCTAssertEqual(other.banner, .none)
    }

    func testRefreshCarryoverWhenDisplayAddedAndRemoved() {
        var m = model()
        m.reduce(.highlightLetter("C"))
        m.reduce(.setRole(1)) // k30, k20, k10
        // Remove k20, add k40.
        m.refresh(rawDisplays: [display(10, main: true), display(30, x: 1920), display(40, x: 3840)])
        XCTAssertEqual(m.roleOrder, ["k30", "k10", "k40"])
        XCTAssertEqual(m.highlightKey, "k30")
        // Remove the highlighted display: highlight moves to the first row.
        m.refresh(rawDisplays: [display(10, main: true), display(40, x: 3840)])
        XCTAssertEqual(m.roleOrder, ["k10", "k40"])
        XCTAssertEqual(m.highlightKey, "k10")
        XCTAssertEqual(Set(m.roleOrder), Set(m.displays.map(\.persistentKey)))
    }

    func testStatusLine() {
        let raw = [
            display(1, main: true), display(2, x: 1920, mirrorOf: nil),
            display(3, x: 1920, mirrorOf: 2),
        ]
        let m = FixerModel(rawDisplays: raw)
        XCTAssertEqual(m.statusLine(for: m.display(forID: 1)!), "Currently main")
        XCTAssertEqual(m.statusLine(for: m.display(forID: 2)!), "Mirrored on C")
        XCTAssertEqual(m.statusLine(for: m.display(forID: 3)!), "Mirroring B")
    }
}

final class LayoutPlannerTests: XCTestCase {
    func testOrigins() {
        let plan = LayoutPlanner.plan([(id: 7, width: 1920), (id: 8, width: 1280), (id: 9, width: 1024)])
        XCTAssertEqual(plan, [
            PlannedOrigin(id: 7, x: 0, y: 0),
            PlannedOrigin(id: 8, x: 1920, y: 0),
            PlannedOrigin(id: 9, x: 3200, y: 0),
        ])
    }
}

final class SavedLayoutStoreTests: XCTestCase {
    func testRoundTripAndReplace() {
        let (defaults, name) = freshDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let store = SavedLayoutStore(defaults: defaults)
        XCTAssertNil(store.load(forKeys: ["a", "b"]))
        store.save(roleOrder: ["b", "a"])
        XCTAssertEqual(store.load(forKeys: ["a", "b"]), ["b", "a"])
        store.save(roleOrder: ["a", "b"])
        XCTAssertEqual(store.load(forKeys: ["b", "a"]), ["a", "b"])
        XCTAssertEqual(SavedLayoutStore.setKey(for: ["b", "a"]), "a|b")
    }
}

final class SingleInstanceTests: XCTestCase {
    func testDetectsOtherInstanceButNotSelf() {
        let me = RunningProcess(pid: 1, executableName: "ScreenHelper")
        let other = RunningProcess(pid: 2, executableName: "ScreenHelper")
        let unrelated = RunningProcess(pid: 3, executableName: "Safari")
        XCTAssertFalse(SingleInstance.anotherInstanceRunning(
            selfPID: 1, executableName: "ScreenHelper", among: [me, unrelated]))
        XCTAssertTrue(SingleInstance.anotherInstanceRunning(
            selfPID: 1, executableName: "ScreenHelper", among: [me, other, unrelated]))
    }
}
