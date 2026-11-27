import AppKit

extension TerminalAgent {
    var icon: NSImage? {
        guard let url = Bundle.main.url(forResource: rawValue, withExtension: "png", subdirectory: "AgentIcons"),
              let image = NSImage(contentsOf: url) else { return nil }
        image.size = NSSize(width: 15, height: 15)
        image.isTemplate = true
        return image
    }
}

@MainActor
final class AgentSwitcher: NSView {
    var onSelect: ((TerminalAgent) -> Void)?
    private var buttons: [TerminalAgent: NSButton] = [:]
    private var agents: [TerminalAgent] = []

    func setAgents(_ agents: [TerminalAgent]) {
        guard self.agents != agents else { return }
        self.agents = agents
        buttons.values.forEach { $0.removeFromSuperview() }
        buttons.removeAll()
        for (index, agent) in agents.enumerated() {
            let button = NSButton(image: agent.icon ?? NSImage(), target: self, action: #selector(selectAgent(_:)))
            button.tag = index
            button.isBordered = false
            button.imagePosition = .imageOnly
            button.imageScaling = .scaleNone
            button.focusRingType = .none
            button.toolTip = AgentShortcuts.key(at: index).map { "\(agent.name) (⌘⌥\($0))" } ?? agent.name
            button.setAccessibilityLabel(agent.name)
            button.wantsLayer = true
            button.layer?.cornerRadius = 6
            button.frame = NSRect(x: CGFloat(index) * NotchGeometry.agentButtonWidth, y: 0,
                                  width: NotchGeometry.agentButtonWidth - 2, height: NotchGeometry.agentSwitcherHeight)
            addSubview(button)
            buttons[agent] = button
        }
        needsLayout = true
    }

    override func layout() {
        super.layout()
        let step = min(NotchGeometry.agentButtonWidth, bounds.width / CGFloat(max(1, agents.count)))
        for (index, agent) in agents.enumerated() {
            buttons[agent]?.frame = NSRect(x: CGFloat(index) * step, y: 0, width: max(0, step - 2),
                                          height: NotchGeometry.agentSwitcherHeight)
        }
    }

    func setSelected(_ selected: TerminalAgent?) {
        for (agent, button) in buttons {
            let active = agent == selected
            button.contentTintColor = active ? .white : NSColor.white.withAlphaComponent(0.62)
            button.layer?.backgroundColor = active ? NSColor.white.withAlphaComponent(0.14).cgColor : nil
            button.setAccessibilityValue(active ? 1 : 0)
        }
    }

    @objc private func selectAgent(_ button: NSButton) {
        guard agents.indices.contains(button.tag) else { return }
        onSelect?(agents[button.tag])
    }
}
