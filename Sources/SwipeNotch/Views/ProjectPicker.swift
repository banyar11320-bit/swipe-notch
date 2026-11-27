import AppKit

@MainActor
final class ProjectPicker: NSPopUpButton {
    var onSelect: ((URL?) -> Void)?
    var onSession: ((TerminalSessionKey) -> Void)?
    var onCloseSession: (() -> Void)?
    var onSettings: (() -> Void)?

    init() {
        super.init(frame: .zero, pullsDown: false)
        bezelStyle = .recessed
        font = .systemFont(ofSize: 12, weight: .medium)
        setAccessibilityLabel("Project folder")
        update(folders: [], selected: nil)
    }

    required init?(coder: NSCoder) { nil }

    func update(folders: [URL], selected: URL?, sessions: [TerminalSessionKey] = [],
                current: TerminalSessionKey? = nil) {
        let menu = NSMenu()
        let home = menu.addItem(withTitle: "Home", action: #selector(selectFolder(_:)), keyEquivalent: "")
        home.target = self
        home.image = NSImage(systemSymbolName: "house", accessibilityDescription: nil)
        for folder in folders {
            let item = menu.addItem(withTitle: folder.lastPathComponent, action: #selector(selectFolder(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = folder
            item.toolTip = folder.path
            item.image = NSImage(systemSymbolName: "folder", accessibilityDescription: nil)
        }
        if sessions.count > 1 {
            menu.addItem(.separator())
            for (index, session) in sessions.enumerated() {
                let item = menu.addItem(withTitle: "Session \(index + 1)", action: #selector(selectSession(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = session
                item.state = session == current ? .on : .off
            }
        }
        menu.addItem(.separator())
        if current != nil {
            let close = menu.addItem(withTitle: "Close Session", action: #selector(closeSession), keyEquivalent: "w")
            close.keyEquivalentModifierMask = .command
            close.target = self
        }
        let settings = menu.addItem(withTitle: "Manage Projects…", action: #selector(openSettings), keyEquivalent: "")
        settings.target = self
        self.menu = menu
        select(selected.flatMap { folder in menu.items.first { ($0.representedObject as? URL) == folder } } ?? home)
        toolTip = selected?.path ?? "Choose a project folder"
    }

    @objc private func selectFolder(_ item: NSMenuItem) {
        onSelect?(item.representedObject as? URL)
    }

    @objc private func selectSession(_ item: NSMenuItem) {
        if let session = item.representedObject as? TerminalSessionKey { onSession?(session) }
    }

    @objc private func closeSession() { onCloseSession?() }

    @objc private func openSettings() { onSettings?() }
}
