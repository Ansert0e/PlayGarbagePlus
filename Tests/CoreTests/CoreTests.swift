import XCTest
@testable import PlayGarbagePlus

final class CoreTests: XCTestCase {
    func makeArr() throws -> Arrangement {
        try Arrangement(sections: [Section(name: "Intro", startBeat: 0, endBeat: 16),
                                   Section(name: "Verso", startBeat: 16, endBeat: 48),
                                   Section(name: "Coro", startBeat: 48, endBeat: 80)])
    }
    func testReorderDoesNotTouchSourceRanges() throws {
        var a = try makeArr(); let before = a.sections
        a.move(from: 2, to: 1); XCTAssertEqual(a.sections, before)
        XCTAssertNotEqual(a.playOrder, before.map(\.id))
        a.restoreOriginalOrder(); XCTAssertEqual(a.playOrder, before.map(\.id))
    }
    func testCombineRequiresAdjacency() throws {
        var a = try makeArr(); let s = a.sections
        XCTAssertThrowsError(try a.combine(s[0].id, s[2].id, name: "X"))
        try a.combine(s[0].id, s[1].id, name: "Intro+Verso")
        XCTAssertEqual(a.sections.first?.endBeat, 48)
    }
    func testJumpPoints() {
        let p = LiveJumpPlanner()
        XCTAssertEqual(p.jumpPoint(mode: .nextBar, beatInSection: 5.2, beatsPerBar: 4, sectionLength: 32), 8)
        XCTAssertEqual(p.jumpPoint(mode: .endOfSection, beatInSection: 5, beatsPerBar: 4, sectionLength: 32), 32)
    }
    func testClickToMainNeedsConfirmation() {
        let v = RoutingValidator(physicalOutputChannels: 2)
        let issues = v.validate([.click: [.main]], mainChannels: [0, 1])
        XCTAssertTrue(issues.contains { $0.needsConfirmation })
    }
    func testDisconnectNeverRedirectsClickToMain() {
        let v = RoutingValidator(physicalOutputChannels: 4)
        let out = v.routeAfterDisconnect([.click: [.physical(channel: 3)]], remainingChannels: 2)
        XCTAssertEqual(out[.click]?.count, 0)
    }
    func testTapTempo() {
        var t = TapTempo(); _ = t.tap(at: 0)
        XCTAssertEqual(t.tap(at: 0.5)!, 120, accuracy: 0.01)
    }
}
