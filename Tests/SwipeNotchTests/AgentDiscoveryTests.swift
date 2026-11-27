import Foundation
import XCTest
@testable import SwipeNotch

final class AgentDiscoveryTests: XCTestCase {
    func testDiscoveryRequiresAnExecutableAndRecognizesCursorAlias() throws {
        let fileManager = FileManager.default
        let directory = fileManager.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try fileManager.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? fileManager.removeItem(at: directory) }

        let codex = directory.appendingPathComponent("codex")
        let claude = directory.appendingPathComponent("claude")
        let gemini = directory.appendingPathComponent("gemini", isDirectory: true)
        let agent = directory.appendingPathComponent("agent")
        try fileManager.createDirectory(at: gemini, withIntermediateDirectories: false)
        for executable in [codex, agent] {
            try Data().write(to: executable)
            try fileManager.setAttributes([.posixPermissions: 0o700], ofItemAtPath: executable.path)
        }
        try Data().write(to: claude)
        XCTAssertEqual(TerminalAgent.detect(in: directory.path), [
            InstalledAgent(agent: .codex, executable: codex.path)
        ])

        let implementation = directory.appendingPathComponent("cursor").appendingPathComponent("cursor-agent")
        try fileManager.createDirectory(at: implementation.deletingLastPathComponent(), withIntermediateDirectories: false)
        try fileManager.moveItem(at: agent, to: implementation)
        try fileManager.createSymbolicLink(at: agent, withDestinationURL: implementation)
        XCTAssertEqual(TerminalAgent.detect(in: directory.path).map(\.agent), [.codex, .cursor])
    }
}
