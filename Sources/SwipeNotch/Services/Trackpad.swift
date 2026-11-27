import AppKit
import CoreFoundation
import Darwin
import OSLog

final class Trackpad {
    private typealias Callback = @convention(c) (
        UnsafeRawPointer, UnsafeRawPointer?, Int32, Double, Int32
    ) -> Void
    private typealias Register = @convention(c) (UnsafeRawPointer, Callback) -> Void
    private typealias Create = @convention(c) () -> Unmanaged<CFArray>?
    private typealias Start = @convention(c) (UnsafeRawPointer, Int32) -> Void
    private typealias Stop = @convention(c) (UnsafeRawPointer) -> Void
    private typealias Flag = @convention(c) (UnsafeRawPointer) -> Bool

    static let shared = Trackpad()
    var onGesture: ((NotchGesture) -> Void)?

    private let log = Logger(subsystem: "local.swipenotch", category: "trackpad")
    private var devices: CFArray?
    private var recognizers: [UInt: SwipeRecognizer] = [:]
    private var stopDevice: Stop?
    private var unregister: Register?

    private static let receive: Callback = { device, touches, count, timestamp, _ in
        guard (0...32).contains(count) else { return }
        var total = CGPoint.zero
        var active = 0
        if let touches {
            // Private MTTouch ABI on 64-bit macOS. Read only the contact stage and normalized position.
            for index in 0..<Int(count) {
                let touch = touches.advanced(by: index * 96)
                let stage = touch.load(fromByteOffset: 20, as: Int32.self)
                guard stage == 3 || stage == 4 else { continue }
                let x = touch.load(fromByteOffset: 32, as: Float.self)
                let y = touch.load(fromByteOffset: 36, as: Float.self)
                guard (0...1).contains(x), (0...1).contains(y) else { continue }
                total.x += CGFloat(x)
                total.y += CGFloat(y)
                active += 1
            }
        }
        let divisor = CGFloat(max(active, 1))
        let center = CGPoint(x: total.x / divisor, y: total.y / divisor)
        let deviceID = UInt(bitPattern: device)
        let fingerCount = active
        DispatchQueue.main.async {
            let trackpad = Trackpad.shared
            guard trackpad.devices != nil else { return }
            if let gesture = trackpad.recognizers[deviceID, default: SwipeRecognizer()]
                .update(count: fingerCount, center: center, timestamp: timestamp) {
                trackpad.onGesture?(gesture)
            }
        }
    }

    func start() -> Bool {
        if devices != nil { return true }
        guard let library = dlopen(
            "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport",
            RTLD_LAZY | RTLD_LOCAL | RTLD_NODELETE
        ) else {
            log.error("Could not load MultitouchSupport")
            return false
        }
        defer { dlclose(library) }

        func symbol<T>(_ name: String, as type: T.Type) -> T? {
            dlsym(library, name).map { unsafeBitCast($0, to: type) }
        }

        guard let create = symbol("MTDeviceCreateList", as: Create.self),
              let register = symbol("MTRegisterContactFrameCallback", as: Register.self),
              let unregister = symbol("MTUnregisterContactFrameCallback", as: Register.self),
              let start = symbol("MTDeviceStart", as: Start.self),
              let stop = symbol("MTDeviceStop", as: Stop.self),
              let running = symbol("MTDeviceIsRunning", as: Flag.self),
              let list = create()?.takeRetainedValue() else {
            log.error("Could not initialize MultitouchSupport device enumeration")
            return false
        }
        log.info("Multitouch devices found: \(CFArrayGetCount(list))")

        let active = CFArrayCreateMutable(nil, 0, nil)!
        for index in 0..<CFArrayGetCount(list) {
            guard let device = CFArrayGetValueAtIndex(list, index) else { continue }
            register(device, Self.receive)
            start(device, 0)
            if running(device) {
                CFArrayAppendValue(active, device)
            } else {
                log.error("Multitouch device did not enter running state")
                unregister(device, Self.receive)
            }
        }
        guard CFArrayGetCount(active) > 0 else { return false }
        // Keep the owning framework array alive while the pointer-only list is in use.
        deviceOwners = list
        devices = active
        self.unregister = unregister
        stopDevice = stop
        return true
    }

    private var deviceOwners: CFArray?

    func stop() {
        guard let devices else { return }
        self.devices = nil
        for index in 0..<CFArrayGetCount(devices) {
            guard let device = CFArrayGetValueAtIndex(devices, index) else { continue }
            unregister?(device, Self.receive)
            stopDevice?(device)
        }
        deviceOwners = nil
        recognizers.removeAll()
    }
}
