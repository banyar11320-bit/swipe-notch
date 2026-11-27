import Foundation

struct TerminalSessionKey: Hashable {
    let id = UUID()
    let agent: TerminalAgent?
    let directory: URL
}

@MainActor
final class ProjectStore {
    static let home = FileManager.default.homeDirectoryForCurrentUser.standardizedFileURL

    private let defaults: UserDefaults
    private(set) var folders: [URL]
    private var selections: [String: String]
    var onChange: (() -> Void)?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        folders = (defaults.stringArray(forKey: "projectFolders") ?? []).map {
            URL(fileURLWithPath: $0, isDirectory: true).standardizedFileURL
        }
        selections = defaults.dictionary(forKey: "projectsByAgent") as? [String: String] ?? [:]
        if selections.isEmpty, let legacy = defaults.string(forKey: "selectedProject") {
            selections[TerminalAgent.codex.rawValue] = legacy
            defaults.set(selections, forKey: "projectsByAgent")
        }
    }

    func add(_ folder: URL) {
        let normalized = folder.resolvingSymlinksInPath().standardizedFileURL
        guard normalized != Self.home.resolvingSymlinksInPath(),
              !folders.contains(normalized), Self.isAvailable(normalized) else { return }
        folders.append(normalized)
        save()
    }

    func remove(_ folder: URL) {
        folders.removeAll { $0 == folder }
        selections = selections.filter { $0.value != folder.path }
        save()
    }

    func folder(for agent: TerminalAgent?) -> URL? {
        guard let path = selections[agent?.rawValue ?? "shell"],
              let folder = folders.first(where: { $0.path == path }),
              Self.isAvailable(folder) else { return nil }
        return folder
    }

    func select(_ folder: URL?, for agent: TerminalAgent?) {
        let key = agent?.rawValue ?? "shell"
        guard folder.map({ folders.contains($0) && Self.isAvailable($0) }) ?? true,
              selections[key] != folder?.path else { return }
        selections[key] = folder?.path
        save()
    }

    static func isAvailable(_ folder: URL) -> Bool {
        var directory: ObjCBool = false
        return FileManager.default.fileExists(atPath: folder.path, isDirectory: &directory) && directory.boolValue
    }

    private func save() {
        defaults.set(folders.map(\.path), forKey: "projectFolders")
        defaults.set(selections, forKey: "projectsByAgent")
        defaults.removeObject(forKey: "selectedProject")
        onChange?()
    }
}
