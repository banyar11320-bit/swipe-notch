import CoreGraphics

enum AgentDirection: Equatable {
    case previous, next

    var offset: Int { self == .next ? 1 : -1 }
}

enum NotchGesture {
    case changed(CGFloat)
    case ended(commit: Bool)
    case switchAgent(AgentDirection)
}

struct SwipeRecognizer {
    private enum Axis {
        case vertical, horizontal
    }

    private var start: CGPoint?
    private var startTime = 0.0
    private var axis: Axis?
    private var distance: CGFloat = 0
    private var finished = false

    mutating func update(count: Int, center: CGPoint, timestamp: Double) -> NotchGesture? {
        guard count == 4 else {
            let result = release(count: count)
            if count == 0 {
                self = Self()
            } else {
                finished = finished || axis != nil || count > 4
                start = nil
                axis = nil
                distance = 0
            }
            return result
        }
        guard !finished else { return nil }
        guard let start else {
            self.start = center
            startTime = timestamp
            return nil
        }
        let horizontal = center.x - start.x
        let down = start.y - center.y
        if axis == nil {
            if down < -0.07 || timestamp - startTime > 0.65 {
                finished = true
                return nil
            }
            if down > 0.022, down > 1.6 * abs(horizontal) {
                axis = .vertical
            } else if abs(horizontal) > 0.032, abs(horizontal) > 1.6 * abs(down) {
                axis = .horizontal
            }
        }
        switch axis {
        case .vertical:
            distance = down
            return .changed(max(0, down))
        case .horizontal:
            distance = horizontal
            return nil
        case nil:
            return nil
        }
    }

    private func release(count: Int) -> NotchGesture? {
        switch axis {
        case .vertical:
            return .ended(commit: count < 4 && distance >= 0.09)
        case .horizontal:
            guard count < 4, abs(distance) >= 0.10 else { return nil }
            // Swiping left brings in the next agent, like moving to the next page.
            return .switchAgent(distance < 0 ? .next : .previous)
        case nil:
            return nil
        }
    }
}
