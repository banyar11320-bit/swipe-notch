import XCTest
@testable import SwipeNotch

final class TerminalActivityTests: XCTestCase {
    func testCodexStatusSurvivesSplitPTYReads() {
        var parser = CodexActivityParser()
        let bytes = Array((
            "noise\u{1b}]0;window title\u{7}" +
            "\u{1b}]7501;state=working:app=codex\u{1b}\\" +
            "\u{1b}]7501;state=blocked:app=codex:kind=permission\u{1b}\\" +
            "\u{1b}]7501;state=done:app=codex\u{7}" +
            "\u{1b}]7501;state=clear\u{1b}\\"
        ).utf8)
        let states = bytes.indices.flatMap { parser.consume(bytes[$0...$0]) }
        XCTAssertEqual(states, [.working, .blocked, .done, .idle])
    }
}
