import AppKit
import QuartzCore

@MainActor
final class NotchPanel: NSPanel {
    private static let surface = NSColor.black
    private let container = NSView()
    private let silhouette = CAShapeLayer()
    private var selected: TerminalAgent = .codex
    private lazy var activityBadge = ActivityBadge { [weak self] agent in self?.reveal(agent: agent) }
    private var terminals: [TerminalAgent: ShellTerminal] = [:]
    private var terminal: ShellTerminal? { terminals[selected] }
    private var previousApp: NSRunningApplication?
    private var savedPresentationOptions: NSApplication.PresentationOptions?
    private var geometry: NotchGeometry?
    private var transition = 0
    private var pulling = false
    private var pullTimer: Timer?
    private var lastPullUpdate: CFTimeInterval = 0
    private var activationFallbackTransition: Int?
    private(set) var isPresented = false

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func becomeKey() {
        super.becomeKey()
        makeFirstResponder(terminal)
    }

    @discardableResult
    func focusTerminal() -> Bool {
        guard isPresented, let terminal else { return false }
        if NSApp.isActive {
            NSApp.presentationOptions = [.autoHideMenuBar, .autoHideDock]
        }
        makeKeyAndOrderFront(nil)
        return makeFirstResponder(terminal) && isKeyWindow && firstResponder === terminal
    }

    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
        // The neck extends into the menu-bar strip above the visible desktop.
        frameRect
    }

    init() {
        super.init(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: true)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 2)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        animationBehavior = .none
        appearance = NSAppearance(named: .darkAqua)

        container.wantsLayer = true
        container.layer?.backgroundColor = Self.surface.cgColor
        container.layer?.mask = silhouette
        contentView = container
    }

    func reveal(agent: TerminalAgent? = nil) {
        if isPresented {
            if let agent, agent != selected { select(agent) }
            requestKeyboardFocus()
            return
        }
        guard let next = prepareGeometry() else { return }
        let start = currentPath ?? next.path(progress: 0)
        stopTrackingPull()
        isPresented = true
        activityBadge.setTerminalVisible(true)
        animate(from: start, to: next.path(progress: 1)) { [weak self] in
            guard let self, self.isPresented else { return }
            self.hasShadow = true
            self.invalidateShadow()
        }
        beginFocusMode()
        select(agent ?? selected)
        requestKeyboardFocus()
    }

    private func select(_ agent: TerminalAgent) {
        guard let geometry else { return }
        terminal?.isHidden = true
        selected = agent

        if let terminal {
            terminal.frame = geometry.terminalFrame
            terminal.isHidden = false
        } else {
            let view = ShellTerminal(frame: geometry.terminalFrame)
            view.font = NSFont(name: "MesloLGSNFM-Regular", size: 13)
                ?? .monospacedSystemFont(ofSize: 13, weight: .regular)
            view.nativeBackgroundColor = Self.surface
            view.nativeForegroundColor = NSColor(srgbRed: 0.87, green: 0.89, blue: 0.93, alpha: 1)
            view.onActivity = { [weak self] activity in
                self?.activityBadge.record(activity, for: agent)
            }
            view.onExit = { [weak self, weak view] in
                guard let self, let view, self.terminals[agent] === view else { return }
                if self.selected == agent { self.dismiss() }
                view.removeFromSuperview()
                self.terminals[agent] = nil
            }
            container.addSubview(view)
            terminals[agent] = view
            view.startShell(agent: agent)
        }
        focusTerminal()
    }

    private var currentPath: CGPath? {
        guard isVisible else { return nil }
        return silhouette.presentation()?.path ?? silhouette.path
    }

    private func prepareGeometry() -> NotchGeometry? {
        if isVisible { return geometry }
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) })
            ?? NSScreen.main else { return nil }

        let next = NotchGeometry(screen: screen)
        geometry = next
        previousApp = NSWorkspace.shared.frontmostApplication
        setFrame(next.frame, display: true)
        silhouette.frame = container.bounds
        terminal?.frame = next.terminalFrame
        return next
    }

    func handlePull(_ event: NotchPull) {
        switch event {
        case .changed(let distance):
            lastPullUpdate = CACurrentMediaTime()
            if !pulling {
                guard isPresented || !isVisible, prepareGeometry() != nil else { return }
                pulling = true
                startPullWatchdog()
                if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
                    hasShadow = false
                    transition += 1
                }
            }
            guard let geometry, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
            let progress = isPresented
                ? 1 + min(distance * 0.22, 0.045)
                : min(distance * 3.1, 1.045)
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            silhouette.removeAnimation(forKey: "notchTransition")
            silhouette.path = geometry.path(progress: progress)
            CATransaction.commit()
            if !isVisible {
                activityBadge.setTerminalVisible(true)
                orderFrontRegardless()
            }

        case .ended(let commit):
            guard pulling else { return }
            stopTrackingPull()
            if commit {
                if isPresented { dismiss() } else { reveal() }
            } else if let geometry, let start = currentPath {
                let expanded = isPresented
                animate(from: start, to: geometry.path(progress: expanded ? 1 : 0), closing: !expanded) { [weak self] in
                    guard let self else { return }
                    if self.isPresented {
                        self.hasShadow = true
                        self.invalidateShadow()
                    } else {
                        self.finishCollapse(restoreFocus: false)
                    }
                }
            }
        }
    }

    private func startPullWatchdog() {
        // A system gesture can interrupt contact delivery before the release frame.
        let timer = Timer(timeInterval: 0.12, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, CACurrentMediaTime() - self.lastPullUpdate > 0.40 else { return }
                self.handlePull(.ended(commit: false))
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        pullTimer = timer
    }

    private func stopTrackingPull() {
        pulling = false
        pullTimer?.invalidate()
        pullTimer = nil
    }

    private func requestKeyboardFocus() {
        focusTerminal()
        guard !NSApp.isActive else { return }
        NSApp.activate()
        let currentTransition = transition
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) { [weak self] in
            guard let self, self.isPresented, self.transition == currentTransition else { return }
            if NSApp.isActive {
                self.focusTerminal()
                return
            }
            // Launch Services can foreground the existing app after a global
            // gesture arrives while another application owns activation.
            guard self.activationFallbackTransition != currentTransition else { return }
            self.activationFallbackTransition = currentTransition
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true
            NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration)
        }
    }

    func dismiss() {
        guard isPresented, let geometry else {
            handlePull(.ended(commit: false))
            return
        }
        stopTrackingPull()
        isPresented = false
        let restoreFocus = isKeyWindow && NSApp.isActive
        let start = currentPath ?? geometry.path(progress: 1)
        hasShadow = false
        animate(from: start, to: geometry.path(progress: 0), closing: true) { [weak self] in
            self?.finishCollapse(restoreFocus: restoreFocus)
        }
    }

    private func finishCollapse(restoreFocus: Bool) {
        let appToRestore = restoreFocus && NSApp.isActive ? previousApp : nil
        orderOut(nil)
        activityBadge.setTerminalVisible(false)
        endFocusMode()
        previousApp = nil
        if let appToRestore, appToRestore != NSRunningApplication.current {
            appToRestore.activate()
        }
    }

    func stopShell() {
        stopTrackingPull()
        endFocusMode()
        terminals.values.forEach { $0.stopShell() }
    }

    private func beginFocusMode() {
        guard savedPresentationOptions == nil else { return }
        savedPresentationOptions = NSApp.presentationOptions
        NSApp.setActivationPolicy(.regular)
        NSApp.presentationOptions = [.autoHideMenuBar, .autoHideDock]
    }

    private func endFocusMode() {
        guard let savedPresentationOptions else { return }
        NSApp.presentationOptions = savedPresentationOptions
        self.savedPresentationOptions = nil
        NSApp.setActivationPolicy(.accessory)
    }

    private func animate(from start: CGPath, to end: CGPath, closing: Bool = false,
                         completion: (() -> Void)? = nil) {
        transition += 1
        let currentTransition = transition
        let animation: CABasicAnimation
        if closing {
            let collapse = CABasicAnimation(keyPath: "path")
            collapse.duration = 0.27
            collapse.timingFunction = CAMediaTimingFunction(controlPoints: 0.31, 0.07, 0.46, 1)
            animation = collapse
        } else {
            let spring = CASpringAnimation(keyPath: "path")
            spring.mass = 0.78
            spring.stiffness = 315
            spring.damping = 22
            spring.duration = spring.settlingDuration
            animation = spring
        }
        animation.fromValue = start
        animation.toValue = end
        let duration = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : animation.duration

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        silhouette.removeAnimation(forKey: "notchTransition")
        silhouette.path = end
        if duration > 0 { silhouette.add(animation, forKey: "notchTransition") }
        CATransaction.commit()

        guard duration > 0 else {
            completion?()
            return
        }
        // Complete even when WindowServer stops rendering an offscreen panel.
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self] in
            guard self?.transition == currentTransition else { return }
            completion?()
        }
    }
}
