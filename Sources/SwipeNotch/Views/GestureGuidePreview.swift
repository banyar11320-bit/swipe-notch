import AppKit
import QuartzCore

@MainActor
final class GestureGuidePreview: NSView {
    enum Tip: CaseIterable {
        case pull, switchAgent, project, duplicate

        var title: String {
            switch self {
            case .pull: "Open from the notch"
            case .switchAgent: "Switch agents"
            case .project: "Choose a project"
            case .duplicate: "Run a second task"
            }
        }

        var instruction: String {
            switch self {
            case .pull: "Pull down with four fingers to open the terminal. Pull down again to hide it."
            case .switchAgent: "With the notch open, swipe left with four fingers for the next agent or right for the previous one."
            case .project: "Add folders in Settings, then choose one from the top-right picker. Each agent remembers its folder."
            case .duplicate: "Press ⌘D to start another session for the same agent and folder. Pick a session from the project menu or press ⌘W to close it."
            }
        }
    }

    private let scene = CALayer()
    private let panel = CALayer()
    private let accent = CALayer()
    private let pointer = CALayer()
    private let trackpad = CALayer()
    private let trackpadLabel = CATextLayer()
    private let fingers = CALayer()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.addSublayer(scene)
        scene.backgroundColor = NSColor(calibratedWhite: 0.12, alpha: 1).cgColor
        scene.cornerRadius = 14
        scene.masksToBounds = true
        panel.backgroundColor = NSColor.black.cgColor
        panel.cornerRadius = 12
        panel.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        panel.borderWidth = 1
        panel.borderColor = NSColor.white.withAlphaComponent(0.12).cgColor
        accent.backgroundColor = NSColor.systemBlue.withAlphaComponent(0.8).cgColor
        accent.cornerRadius = 5
        pointer.backgroundColor = NSColor.white.cgColor
        pointer.cornerRadius = 4
        scene.addSublayer(panel)
        scene.addSublayer(accent)
        scene.addSublayer(pointer)
        trackpad.backgroundColor = NSColor(calibratedWhite: 0.24, alpha: 1).cgColor
        trackpad.borderColor = NSColor(calibratedWhite: 0.51, alpha: 1).cgColor
        trackpad.borderWidth = 1
        trackpad.cornerRadius = 13
        scene.addSublayer(trackpad)
        trackpadLabel.string = "Trackpad"
        trackpadLabel.foregroundColor = NSColor.white.withAlphaComponent(0.62).cgColor
        trackpadLabel.fontSize = 9
        trackpadLabel.alignmentMode = .center
        trackpadLabel.contentsScale = 2
        trackpad.addSublayer(trackpadLabel)
        scene.addSublayer(fingers)
        for index in 0..<4 {
            let dot = CALayer()
            dot.frame = CGRect(x: CGFloat(index) * 15, y: 0, width: 9, height: 9)
            dot.backgroundColor = NSColor.white.withAlphaComponent(0.84).cgColor
            dot.cornerRadius = 4.5
            fingers.addSublayer(dot)
        }
        setAccessibilityElement(false)
    }

    required init?(coder: NSCoder) { nil }

    func stop() { [panel, accent, pointer, fingers].forEach { $0.removeAllAnimations() } }

    func show(_ tip: Tip) {
        stop()
        let width = bounds.width
        let height = bounds.height
        let center = width / 2
        let expanded = CGRect(x: center - 125, y: height - 111, width: 250, height: 111)
        let collapsed = CGRect(x: center - 36, y: height - 14, width: 72, height: 14)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        scene.frame = bounds
        panel.frame = expanded
        accent.frame = CGRect(x: expanded.minX + 14, y: expanded.maxY - 24, width: 23, height: 11)
        pointer.frame = CGRect(x: 0, y: 0, width: 8, height: 8)
        trackpad.frame = CGRect(x: center - 104, y: 5, width: 208, height: 76)
        trackpadLabel.frame = CGRect(x: 0, y: 57, width: 208, height: 12)
        trackpad.isHidden = tip != .pull && tip != .switchAgent
        fingers.frame = CGRect(x: center - 26, y: 43, width: 54, height: 9)
        accent.isHidden = false
        pointer.isHidden = true
        fingers.isHidden = true
        CATransaction.commit()

        let animate = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        switch tip {
        case .pull:
            accent.isHidden = true
            fingers.isHidden = false
            if animate {
                move(panel, key: "bounds.size", values: [collapsed.size, expanded.size, expanded.size, collapsed.size])
                move(panel, key: "position", values: [CGPoint(x: collapsed.midX, y: collapsed.midY),
                                                       CGPoint(x: expanded.midX, y: expanded.midY),
                                                       CGPoint(x: expanded.midX, y: expanded.midY),
                                                       CGPoint(x: collapsed.midX, y: collapsed.midY)])
                travel(fingers, by: CGVector(dx: 0, dy: -32))
            }
        case .switchAgent:
            fingers.isHidden = false
            if animate {
                travel(fingers, by: CGVector(dx: -60, dy: 0))
                travel(accent, by: CGVector(dx: 32, dy: 0))
            }
        case .project:
            accent.frame.origin.x = expanded.maxX - 45
            pointer.isHidden = false
            pointer.position = CGPoint(x: expanded.maxX - 32, y: expanded.maxY - 19)
            if animate { pulse(pointer) }
        case .duplicate:
            accent.frame = CGRect(x: center - 44, y: height - 87, width: 88, height: 20)
            if animate {
                move(accent, key: "bounds.size", values: [CGSize(width: 35, height: 20),
                                                           accent.bounds.size, accent.bounds.size, CGSize(width: 35, height: 20)])
            }
        }
    }

    private func travel(_ layer: CALayer, by delta: CGVector) {
        let start = layer.position
        let end = CGPoint(x: start.x + delta.dx, y: start.y + delta.dy)
        move(layer, key: "position", values: [start, end, end, start])
    }

    private func pulse(_ layer: CALayer) {
        move(layer, key: "transform.scale", values: [1, 1.65, 1, 1])
    }

    private func move(_ layer: CALayer, key: String, values: [Any]) {
        let animation = CAKeyframeAnimation(keyPath: key)
        animation.values = values
        animation.keyTimes = [0, 0.30, 0.74, 1]
        animation.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: 3)
        animation.duration = 2.25
        animation.repeatCount = .infinity
        layer.add(animation, forKey: key)
    }
}
