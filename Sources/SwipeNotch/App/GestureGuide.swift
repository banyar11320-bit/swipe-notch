import AppKit

@MainActor
final class GestureGuide: NSObject, NSWindowDelegate {
    private static let suppressionKey = "hideGestureGuide"

    static var shouldShowAtLaunch: Bool {
        !UserDefaults.standard.bool(forKey: suppressionKey)
    }

    static func show(allowSuppression: Bool) {
        let guide = GestureGuide(allowSuppression: allowSuppression)
        let policy = NSApp.activationPolicy()
        NSApp.setActivationPolicy(.regular)
        NSApp.activate()
        guide.window.center()
        guide.window.makeKeyAndOrderFront(nil)
        withExtendedLifetime(guide) { _ = NSApp.runModal(for: guide.window) }
        if allowSuppression, guide.suppression.state == .on {
            UserDefaults.standard.set(true, forKey: suppressionKey)
        }
        NSApp.setActivationPolicy(policy)
    }

    private let window: NSWindow
    private let artwork = GestureGuidePreview(frame: .zero)
    private let heading = NSTextField(labelWithString: "")
    private let instruction = NSTextField(wrappingLabelWithString: "")
    private let progress = NSTextField(labelWithString: "")
    private let suppression = NSButton(checkboxWithTitle: "Don’t show again", target: nil, action: nil)
    private lazy var back = NSButton(title: "Back", target: self, action: #selector(previousStep))
    private lazy var next = NSButton(title: "Next", target: self, action: #selector(nextStep))
    private var step = 0

    private init(allowSuppression: Bool) {
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 470, height: 370),
                          styleMask: [.titled, .closable], backing: .buffered, defer: false)
        super.init()
        window.title = "Swipe Notch Guide"
        window.isReleasedWhenClosed = false
        window.delegate = self
        let content = NSView(frame: window.contentLayoutRect)
        window.contentView = content

        artwork.frame = NSRect(x: 24, y: 141, width: 422, height: 205)
        heading.frame = NSRect(x: 24, y: 104, width: 422, height: 25)
        heading.font = .systemFont(ofSize: 20, weight: .semibold)
        instruction.frame = NSRect(x: 24, y: 58, width: 422, height: 39)
        instruction.font = .systemFont(ofSize: 13)
        instruction.textColor = .secondaryLabelColor
        progress.frame = NSRect(x: 25, y: 18, width: 55, height: 20)
        progress.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)
        progress.textColor = .secondaryLabelColor
        suppression.frame = NSRect(x: 87, y: 17, width: 155, height: 22)
        suppression.isHidden = !allowSuppression
        back.frame = NSRect(x: 277, y: 13, width: 78, height: 30)
        next.frame = NSRect(x: 360, y: 13, width: 86, height: 30)
        next.keyEquivalent = "\r"
        for view in [artwork, heading, instruction, progress, suppression, back, next] {
            content.addSubview(view)
        }
        update()
    }

    func windowWillClose(_ notification: Notification) {
        artwork.stop()
        NSApp.stopModal()
    }

    @objc private func previousStep() {
        guard step > 0 else { return }
        step -= 1
        update()
    }

    @objc private func nextStep() {
        guard step < GestureGuidePreview.Tip.allCases.count - 1 else {
            window.close()
            return
        }
        step += 1
        update()
    }

    private func update() {
        let tip = GestureGuidePreview.Tip.allCases[step]
        heading.stringValue = tip.title
        instruction.stringValue = tip.instruction
        progress.stringValue = "\(step + 1) of \(GestureGuidePreview.Tip.allCases.count)"
        back.isEnabled = step > 0
        next.title = step == GestureGuidePreview.Tip.allCases.count - 1 ? "Done" : "Next"
        artwork.show(tip)
    }
}
