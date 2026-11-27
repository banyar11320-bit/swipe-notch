import Foundation

enum TerminalActivity: String {
    case idle, working, blocked, done, error

    init?(protocolState: String) {
        self.init(rawValue: protocolState == "clear" ? "idle" : protocolState)
    }
}

// PTY reads can split an OSC message at any byte, including its terminator.
struct CodexActivityParser {
    private var afterEscape = false
    private var payload: [UInt8]?
    private let prefix = Array("7501;".utf8)

    mutating func consume(_ bytes: ArraySlice<UInt8>) -> [TerminalActivity] {
        var events: [TerminalActivity] = []
        for byte in bytes {
            if afterEscape, byte == 0x5D {
                payload = []
            } else if let buffer = payload {
                if byte == 0x07 || (afterEscape && byte == 0x5C) {
                    if let event = decode(buffer) { events.append(event) }
                    payload = nil
                } else if byte != 0x1B {
                    let index = buffer.count
                    if index >= 256 || (index < prefix.count && byte != prefix[index]) || afterEscape {
                        payload = nil
                    } else {
                        payload?.append(byte)
                    }
                }
            }
            afterEscape = byte == 0x1B
        }
        return events
    }

    private func decode(_ buffer: [UInt8]) -> TerminalActivity? {
        guard buffer.starts(with: prefix) else { return nil }
        let fields = String(decoding: buffer.dropFirst(prefix.count), as: UTF8.self).split(separator: ":")
        guard let state = fields.first, state.hasPrefix("state=") else { return nil }
        let value = String(state.dropFirst("state=".count))
        guard value == "clear" || fields.contains("app=codex") else { return nil }
        return TerminalActivity(protocolState: value)
    }
}
