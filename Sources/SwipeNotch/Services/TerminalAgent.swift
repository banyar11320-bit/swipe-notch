import Foundation

enum TerminalAgent: String, CaseIterable, Identifiable {
    case codex, claude, opencode, pi

    var id: Self { self }

    var name: String {
        switch self {
        case .codex: "Codex"
        case .claude: "Claude"
        case .opencode: "OpenCode"
        case .pi: "Pi"
        }
    }

    var symbol: String {
        switch self {
        case .codex: "chevron.left.forwardslash.chevron.right"
        case .claude: "asterisk"
        case .opencode: "square.terminal"
        case .pi: "circle.hexagongrid"
        }
    }

    static func searchPath(_ path: String?) -> String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return "/opt/homebrew/bin:/usr/local/bin:\(home)/.local/bin:\(home)/.opencode/bin:" +
            (path ?? "/usr/bin:/bin:/usr/sbin:/sbin")
    }
}
