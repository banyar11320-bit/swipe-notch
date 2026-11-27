import AppKit
import Carbon.HIToolbox
import OSLog

@main
@MainActor
final class SwipeNotchApp: NSObject, NSApplicationDelegate {
    private let log = Logger(subsystem: "local.swipenotch", category: "app")
    private lazy var panel = NotchPanel()
    private let discovery = AgentDiscovery()
    private let menu = StatusMenuController()
    private var hotKey: EventHotKeyRef?
    private var hotKeyHandler: EventHandlerRef?
    private var gesturesEnabled = false
    static func main() {
        let app = NSApplication.shared
        let delegate = SwipeNotchApp()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        menu.onTogglePanel = { [weak self] in self?.togglePanel() }
        menu.onToggleGestures = { [weak self] in self?.toggleGestures() }
        menu.onOpenAgent = { [weak self] agent in self?.panel.reveal(agent: agent) }
        menu.onMenuOpen = { [weak self] in self?.discovery.refresh() }
        panel.onReveal = { [weak self] in self?.discovery.refresh() }
        discovery.onChange = { [weak self] installed in self?.updateAgents(installed) }
        updateAgents(discovery.installed)
        menu.install()
        menu.startUsageUpdates()
        installHotKey()
        Trackpad.shared.onGesture = { [weak self] gesture in self?.panel.handleGesture(gesture) }
        if UserDefaults.standard.object(forKey: "trackpadEnabled") as? Bool ?? true {
            setGestures(true)
        }
        panel.reveal()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        panel.reveal()
        return false
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        guard panel.isPresented else { return }
        let focused = panel.focusTerminal()
        let menuBarAutoHide = NSApp.currentSystemPresentationOptions.contains(.autoHideMenuBar)
        log.info("Terminal focused: \(focused), menu bar auto-hide: \(menuBarAutoHide)")
    }

    func applicationDidResignActive(_ notification: Notification) {
        panel.dismiss()
    }

    func applicationWillTerminate(_ notification: Notification) {
        menu.stopUsageUpdates()
        panel.stopShell()
        Trackpad.shared.stop()
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let hotKeyHandler { RemoveEventHandler(hotKeyHandler) }
    }

    private func updateAgents(_ installed: [InstalledAgent]) {
        panel.updateAgents(installed)
        menu.setInstalledAgents(installed)
    }

    private func installHotKey() {
        var event = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let target = GetApplicationEventTarget()
        let status = InstallEventHandler(target, { _, _, context in
            guard let context else { return OSStatus(eventNotHandledErr) }
            let delegate = Unmanaged<SwipeNotchApp>.fromOpaque(context).takeUnretainedValue()
            DispatchQueue.main.async { delegate.togglePanel() }
            return noErr
        }, 1, &event, Unmanaged.passUnretained(self).toOpaque(), &hotKeyHandler)
        guard status == noErr else { return }
        let key = EventHotKeyID(signature: 0x4E544348, id: 1)
        let registration = RegisterEventHotKey(UInt32(kVK_Space), UInt32(controlKey | optionKey), key, target, 0, &hotKey)
        if registration == noErr {
            menu.showHotKeyHint()
        }
    }

    private func togglePanel() {
        if panel.isPresented { panel.dismiss() } else { panel.reveal() }
    }

    private func toggleGestures() {
        let enabled = !gesturesEnabled
        UserDefaults.standard.set(enabled, forKey: "trackpadEnabled")
        setGestures(enabled)
    }

    private func setGestures(_ enabled: Bool) {
        if enabled {
            gesturesEnabled = Trackpad.shared.start()
        } else {
            panel.handleGesture(.ended(commit: false))
            Trackpad.shared.stop()
            gesturesEnabled = false
        }
        menu.updateGestureState(requested: enabled, enabled: gesturesEnabled)
        log.info("Four-finger listener active: \(self.gesturesEnabled)")
    }
}
