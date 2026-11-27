import Foundation

struct UsageMeter: Decodable {
    let label: String
    let remaining: Double
    let reset: Date?

    enum CodingKeys: String, CodingKey {
        case label, remaining, reset
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        label = try values.decode(String.self, forKey: .label)
        remaining = try values.decode(Double.self, forKey: .remaining)
        if let seconds = try? values.decode(Double.self, forKey: .reset), seconds > 0 {
            reset = Date(timeIntervalSince1970: seconds)
        } else if let timestamp = try? values.decode(String.self, forKey: .reset) {
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions.insert(.withFractionalSeconds)
            let fractional = formatter.date(from: timestamp)
            formatter.formatOptions.remove(.withFractionalSeconds)
            reset = fractional ?? formatter.date(from: timestamp)
        } else {
            reset = nil
        }
    }
}

struct UsageSnapshot: Decodable {
    let meters: [UsageMeter]
    let balance: String?
}

private struct UsageReport: Decodable {
    let codex: UsageSnapshot
    let claude: UsageSnapshot
    let opencode: UsageSnapshot
    let piProvider: String?
}

@MainActor
final class AgentUsage {
    var onChange: (() -> Void)?
    private(set) var refreshing = false
    private(set) var updatedAt: Date?
    private(set) var isStale = false
    private var report: UsageReport?
    private var timer: Timer?

    func activate() {
        refreshIfNeeded()
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 900, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refreshIfNeeded() }
        }
    }

    func deactivate() {
        timer?.invalidate()
        timer = nil
    }

    func refreshIfNeeded() {
        if updatedAt.map({ Date().timeIntervalSince($0) >= 900 }) ?? true { refresh() }
    }

    func refresh() {
        guard !refreshing else { return }
        refreshing = true
        onChange?()
        Task {
            let latest = await Task.detached(priority: .utility) { Self.probe() }.value
            if let latest {
                report = latest
                updatedAt = Date()
            }
            isStale = latest == nil
            refreshing = false
            onChange?()
        }
    }

    func snapshot(for agent: TerminalAgent) -> UsageSnapshot? {
        switch agent {
        case .codex: return report?.codex
        case .claude: return report?.claude
        case .opencode: return report?.opencode
        case .pi:
            if let provider = piProvider {
                return snapshot(for: provider)
            }
            return nil
        default:
            return nil
        }
    }

    var piProvider: TerminalAgent? {
        switch report?.piProvider {
        case "openai-codex": .codex
        case "anthropic": .claude
        case "opencode-go", "opencode": .opencode
        default: nil
        }
    }

    nonisolated private static func probe() -> UsageReport? {
        guard let script = Bundle.main.url(forResource: "agent_usage", withExtension: "py") else { return nil }
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-lic", "exec /usr/bin/python3 \"$1\"", "notch-usage", script.path]
        process.currentDirectoryURL = FileManager.default.homeDirectoryForCurrentUser
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = TerminalAgent.searchPath(environment["PATH"])
        process.environment = environment
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
            let data = output.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            // Login profiles may print banners before the collector report.
            guard let line = data.split(separator: 10).last else { return nil }
            return try JSONDecoder().decode(UsageReport.self, from: Data(line))
        } catch {
            return nil
        }
    }
}
