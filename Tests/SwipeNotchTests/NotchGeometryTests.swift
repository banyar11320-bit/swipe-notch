import CoreGraphics
import XCTest
@testable import SwipeNotch

final class NotchGeometryTests: XCTestCase {
    func testRoundedCompactPathFitsInsideTheCameraCutout() {
        let geometry = NotchGeometry(screenFrame: CGRect(x: 0, y: 0, width: 1710, height: 1112),
                                     notchHeight: 38, leftEdge: 751, rightEdge: 959)
        let compact = geometry.path(progress: 0)
        let bounds = compact.boundingBoxOfPath
        XCTAssertLessThan(bounds.height, geometry.notchHeight)
        XCTAssertLessThan(bounds.width, geometry.notchWidth)
        XCTAssertFalse(compact.contains(CGPoint(x: bounds.minX + 1, y: bounds.minY + 1)))
        XCTAssertTrue(compact.contains(CGPoint(x: bounds.midX, y: bounds.minY + 1)))
    }

    func testTerminalStartsJustBelowTheCutout() {
        let geometry = NotchGeometry(screenFrame: CGRect(x: 0, y: 0, width: 1710, height: 1112),
                                     notchHeight: 38)
        XCTAssertEqual(geometry.frame.height - geometry.terminalFrame().maxY, 50)
    }
    func testSwitcherFitsBesideTheCameraWithoutAddingTerminalPadding() {
        let geometry = NotchGeometry(screenFrame: CGRect(x: 0, y: 0, width: 1710, height: 1112),
                                     notchHeight: 38, leftEdge: 751, rightEdge: 959)
        let switcher = geometry.agentSwitcherFrame(count: TerminalAgent.allCases.count)
        let cutoutLeft = (geometry.frame.width - geometry.notchWidth) / 2
        XCTAssertLessThan(switcher.maxX, cutoutLeft)
        XCTAssertEqual(geometry.terminalFrame(agentCount: TerminalAgent.allCases.count), geometry.terminalFrame())
    }

    func testSwitcherClearsTerminalContentWithoutAPhysicalNotch() {
        let geometry = NotchGeometry(screenFrame: CGRect(x: 0, y: 0, width: 1280, height: 800), notchHeight: 0)
        XCTAssertGreaterThan(geometry.agentSwitcherFrame(count: 4).minY,
                             geometry.terminalFrame(agentCount: 4).maxY)
    }
}
