import CoreGraphics
import XCTest
@testable import SwipeNotch

final class SwipeRecognizerTests: XCTestCase {
    func testDownwardPullCommitsOnlyOnceOnRelease() {
        var recognizer = SwipeRecognizer()
        XCTAssertNil(recognizer.update(count: 4, center: CGPoint(x: 0.5, y: 0.6), timestamp: 0))
        guard case .changed(let distance) = recognizer.update(
            count: 4, center: CGPoint(x: 0.5, y: 0.4), timestamp: 0.1
        ) else {
            return XCTFail("Expected a live pull update")
        }
        XCTAssertEqual(distance, 0.2, accuracy: 0.001)
        guard case .ended(commit: true) = recognizer.update(count: 3, center: .zero, timestamp: 0.2) else {
            return XCTFail("Expected the pull to commit on release")
        }
        XCTAssertNil(recognizer.update(count: 4, center: CGPoint(x: 0.5, y: 0.36), timestamp: 0.24))
        XCTAssertNil(recognizer.update(count: 0, center: .zero, timestamp: 0.3))
    }

    func testUpwardSwipeAndShortPullDoNotCommit() {
        var recognizer = SwipeRecognizer()
        _ = recognizer.update(count: 4, center: CGPoint(x: 0.5, y: 0.5), timestamp: 0)
        XCTAssertNil(recognizer.update(count: 4, center: CGPoint(x: 0.5, y: 0.7), timestamp: 0.1))
        XCTAssertNil(recognizer.update(count: 0, center: .zero, timestamp: 0.2))
        _ = recognizer.update(count: 4, center: CGPoint(x: 0.5, y: 0.6), timestamp: 1)
        guard case .changed = recognizer.update(count: 4, center: CGPoint(x: 0.5, y: 0.55), timestamp: 1.1),
              case .ended(commit: false) = recognizer.update(count: 0, center: .zero, timestamp: 1.2) else {
            return XCTFail("Expected a short pull to preview and then cancel")
        }
    }

    func testHorizontalSwipesSwitchOnceOnRelease() {
        for (endX, direction) in [(0.27, AgentDirection.next), (0.73, .previous)] {
            var recognizer = SwipeRecognizer()
            XCTAssertNil(recognizer.update(count: 4, center: CGPoint(x: 0.5, y: 0.6), timestamp: 0))
            XCTAssertNil(recognizer.update(count: 4, center: CGPoint(x: endX, y: 0.59), timestamp: 0.1))
            guard case .switchAgent(let actual) = recognizer.update(count: 3, center: .zero, timestamp: 0.2) else {
                return XCTFail("Expected a single horizontal switch")
            }
            XCTAssertEqual(actual, direction)
            XCTAssertNil(recognizer.update(count: 4, center: CGPoint(x: endX, y: 0.59), timestamp: 0.21))
            XCTAssertNil(recognizer.update(count: 0, center: .zero, timestamp: 0.3))
        }
    }

    func testShortHorizontalSwipeAndFifthFingerDoNotSwitch() {
        for (distance, fingers) in [(0.08, 0), (0.25, 5)] {
            var recognizer = SwipeRecognizer()
            _ = recognizer.update(count: 4, center: CGPoint(x: 0.5, y: 0.5), timestamp: 0)
            XCTAssertNil(recognizer.update(count: 4, center: CGPoint(x: 0.5 + distance, y: 0.5), timestamp: 0.1))
            XCTAssertNil(recognizer.update(count: fingers, center: .zero, timestamp: 0.2))
        }
    }
}
