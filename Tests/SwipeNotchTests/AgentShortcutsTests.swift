import XCTest
@testable import SwipeNotch

final class AgentShortcutsTests: XCTestCase {
    func testDisplayedShortcutsResolveToTheSameInstalledSlots() {
        let count = TerminalAgent.allCases.count
        let keys = (0..<count).compactMap(AgentShortcuts.key(at:))
        XCTAssertEqual(Set(keys).count, count)
        for (index, key) in keys.enumerated() {
            XCTAssertEqual(AgentShortcuts.index(for: key, count: count), index)
        }
        XCTAssertNil(AgentShortcuts.index(for: "3", count: 2))
    }
}
