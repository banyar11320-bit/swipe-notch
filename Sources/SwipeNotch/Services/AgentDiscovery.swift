import Foundation

@MainActor
final class AgentDiscovery {
    private(set) var installed = TerminalAgent.detect(in: TerminalAgent.searchPath(ProcessInfo.processInfo.environment["PATH"]))
    var onChange: (([InstalledAgent]) -> Void)?
    private var refreshing = false

    func refresh() {
        guard !refreshing else { return }
        refreshing = true
        Task {
            let updated = await Task.detached(priority: .utility) { Self.discover() }.value
            refreshing = false
            guard updated != installed else { return }
            installed = updated
            onChange?(updated)
        }
    }

    nonisolated private static func discover() -> [InstalledAgent] {
        var environment = ProcessInfo.processInfo.environment
        let fallback = TerminalAgent.searchPath(environment["PATH"])
        environment["PATH"] = fallback
        let process = Process()
        let output = Pipe()
        let marker = "__SWIPE_NOTCH_PATH__="
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-lic", "printf '\\n" + marker + "%s\\n' \"$PATH\""]
        process.environment = environment
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do {
            try process.run()
        } catch {
            return TerminalAgent.detect(in: fallback)
        }
        let timeout = DispatchWorkItem {
            if process.isRunning { kill(process.processIdentifier, SIGKILL) }
            try? output.fileHandleForReading.close()
        }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 3, execute: timeout)
        let data = try? output.fileHandleForReading.readToEnd()
        timeout.cancel()
        process.waitUntilExit()

        let loginPath = data.map { String(decoding: $0, as: UTF8.self) }
            .flatMap { $0.split(whereSeparator: \.isNewline).last { $0.hasPrefix(marker) } }
            .map { String($0.dropFirst(marker.count)) }
        return TerminalAgent.detect(in: loginPath.map(TerminalAgent.searchPath) ?? fallback)
    }
}
