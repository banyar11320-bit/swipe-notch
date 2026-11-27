import AppKit

@MainActor
final class ActivityBadge: NSPanel {
    private struct Entry {
        let session: TerminalSessionKey
        let state: TerminalActivity
    }

    private let titleLabel = NSTextField(labelWithString: "")
    private let stateLabel = NSTextField(labelWithString: "")
    private let spinner = NSProgressIndicator()
    private let dot = NSView()
    private let onOpen: (TerminalSessionKey) -> Void
    private var entries: [TerminalSessionKey: Entry] = [:]
    private var expiry: [TerminalSessionKey: DispatchWorkItem] = [:]
    private var showing: TerminalSessionKey?
    private var terminalVisible = false

    init(onOpen: @escaping (TerminalSessionKey) -> Void) {
        self.onOpen = onOpen
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered, defer: true)
        level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        hidesOnDeactivate = false
        isMovable = false
        appearance = NSAppearance(named: .darkAqua)

        let surface = NSView()
        surface.wantsLayer = true
        surface.layer?.backgroundColor = NSColor.black.cgColor
        surface.layer?.cornerRadius = 13
        surface.layer?.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        contentView = surface

        titleLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        stateLabel.font = .monospacedDigitSystemFont(ofSize: 10, weight: .medium)
        stateLabel.alignment = .right
        titleLabel.textColor = .white
        stateLabel.textColor = NSColor.white.withAlphaComponent(0.76)
        spinner.style = .spinning
        spinner.controlSize = .small
        spinner.isDisplayedWhenStopped = false
        dot.wantsLayer = true
        dot.layer?.cornerRadius = 3
        for view in [dot, titleLabel, stateLabel, spinner] { surface.addSubview(view) }
    }

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        frameRect
    }

    func setTerminalVisible(_ visible: Bool) {
        terminalVisible = visible
        refreshBadge()
    }

    func record(_ state: TerminalActivity, for session: TerminalSessionKey) {
        expiry.removeValue(forKey: session)?.cancel()
        if state == .idle {
            entries[session] = nil
        } else {
            entries[session] = Entry(session: session, state: state)
        }
        if state == .done {
            let task = DispatchWorkItem { [weak self] in self?.record(.idle, for: session) }
            expiry[session] = task
            DispatchQueue.main.asyncAfter(deadline: .now() + 5, execute: task)
        }
        refreshBadge()
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseUp, let showing {
            onOpen(showing)
        } else {
            super.sendEvent(event)
        }
    }

    private func refreshBadge() {
        let ordered = entries.values.sorted { $0.session.directory.path < $1.session.directory.path }
        guard !terminalVisible,
              let entry = ordered.first(where: { $0.state == .blocked || $0.state == .error }) ??
                          ordered.first(where: { $0.state == .working }) ?? ordered.first,
              let agent = entry.session.agent,
              let screen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) ?? NSScreen.main else {
            showing = nil
            spinner.stopAnimation(nil)
            orderOut(nil)
            return
        }

        let left = screen.auxiliaryTopLeftArea?.maxX ?? screen.frame.midX - 105
        let right = screen.auxiliaryTopRightArea?.minX ?? screen.frame.midX + 105
        let width = max(210, right - left)
        let safeArea = screen.safeAreaInsets.top
        let top = safeArea > 0 ? screen.frame.maxY : screen.visibleFrame.maxY
        let height = safeArea + 29
        setFrame(NSRect(x: (left + right - width) / 2, y: top - height, width: width, height: height), display: false)

        let state: String
        switch entry.state {
        case .idle: state = ""
        case .working: state = "Working"
        case .blocked: state = "Needs input"
        case .done: state = "Finished"
        case .error: state = "Needs attention"
        }
        let extra = entries.count > 1 ? " +\(entries.count - 1)" : ""
        titleLabel.stringValue = agent.name + extra
        stateLabel.stringValue = state
        contentView?.toolTip = "\(agent.name) · \(entry.session.directory.lastPathComponent) · \(state). Click to open."
        showing = entry.session

        let color: NSColor
        switch agent {
        case .codex: color = .systemBlue
        case .claude: color = .systemOrange
        case .opencode: color = .systemTeal
        case .pi: color = .systemPurple
        default: color = .white
        }
        dot.layer?.backgroundColor = color.cgColor
        dot.frame = NSRect(x: 13, y: 12, width: 6, height: 6)
        titleLabel.frame = NSRect(x: 25, y: 7, width: 77, height: 16)
        stateLabel.frame = NSRect(x: 101, y: 7, width: width - 114, height: 15)
        spinner.frame = NSRect(x: width - 25, y: 7, width: 15, height: 15)
        if entry.state == .working {
            stateLabel.frame.size.width -= 18
            spinner.startAnimation(nil)
        } else {
            spinner.stopAnimation(nil)
        }
        if !isVisible { orderFrontRegardless() }
        displayIfNeeded()
    }
}
