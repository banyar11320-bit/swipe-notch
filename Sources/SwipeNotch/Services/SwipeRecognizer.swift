import CoreGraphics

enum NotchPull {
    case changed(CGFloat)
    case ended(commit: Bool)
}

struct SwipeRecognizer {
    private var start: CGPoint?
    private var startTime = 0.0
    private var distance: CGFloat?
    private var finished = false

    mutating func update(count: Int, center: CGPoint, timestamp: Double) -> NotchPull? {
        guard count == 4 else {
            let result = distance.map { NotchPull.ended(commit: count < 4 && $0 >= 0.12) }
            if count == 0 {
                self = Self()
            } else {
                finished = finished || result != nil || count > 4
                start = nil
                distance = nil
            }
            return result
        }
        guard !finished else { return nil }
        guard let start else {
            self.start = center
            startTime = timestamp
            return nil
        }
        let horizontal = abs(center.x - start.x)
        let down = start.y - center.y
        if distance == nil {
            if down < -0.07 || horizontal > 0.12 || timestamp - startTime > 0.65 {
                finished = true
                return nil
            }
            guard down > 0.028, down > 1.6 * horizontal else { return nil }
        }
        distance = down
        return .changed(max(0, down))
    }
}
