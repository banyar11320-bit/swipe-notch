import Foundation

enum TerminalAgent: String, CaseIterable, Identifiable {
    case codex, claude, opencode, pi
    case copilot, cursor, gemini, antigravity, cline, kiro, amp

    var id: Self { self }

    var name: String {
        switch self {
        case .codex: "Codex"
        case .claude: "Claude Code"
        case .opencode: "OpenCode"
        case .pi: "Pi"
        case .copilot: "GitHub Copilot"
        case .cursor: "Cursor"
        case .gemini: "Gemini CLI"
        case .antigravity: "Antigravity"
        case .cline: "Cline"
        case .kiro: "Kiro"
        case .amp: "Amp"
        }
    }

    var commands: [String] {
        switch self {
        case .cursor: ["cursor-agent", "agent"]
        case .antigravity: ["agy"]
        case .kiro: ["kiro-cli"]
        default: [rawValue]
        }
    }

    static func searchPath(_ path: String?) -> String {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let fallback = "/opt/homebrew/bin:/usr/local/bin:\(home)/.local/bin:\(home)/.opencode/bin"
        return (path ?? "/usr/bin:/bin:/usr/sbin:/sbin") + ":" + fallback
    }

    static func detect(in path: String, fileManager: FileManager = .default) -> [InstalledAgent] {
        let directories = path.split(separator: ":").filter { $0.hasPrefix("/") }
        return allCases.compactMap { agent in
            for command in agent.commands {
                for directory in directories {
                    let candidate = URL(fileURLWithPath: String(directory), isDirectory: true)
                        .appendingPathComponent(command)
                    var isDirectory: ObjCBool = false
                    guard fileManager.fileExists(atPath: candidate.path, isDirectory: &isDirectory),
                          !isDirectory.boolValue, fileManager.isExecutableFile(atPath: candidate.path) else { continue }
                    if agent == .cursor && command == "agent" &&
                        candidate.resolvingSymlinksInPath().lastPathComponent != "cursor-agent" {
                        continue
                    }
                    return InstalledAgent(agent: agent, executable: candidate.path)
                }
            }
            return nil
        }
    }
}

struct InstalledAgent: Equatable {
    let agent: TerminalAgent
    let executable: String
}
