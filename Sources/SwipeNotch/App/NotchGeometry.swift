import AppKit

struct NotchGeometry {
    let frame: NSRect
    let notchHeight: CGFloat
    let notchWidth: CGFloat

    init(screen: NSScreen) {
        self.init(screenFrame: screen.frame, notchHeight: screen.safeAreaInsets.top,
                  leftEdge: screen.auxiliaryTopLeftArea?.maxX, rightEdge: screen.auxiliaryTopRightArea?.minX)
    }

    init(screenFrame: CGRect, notchHeight: CGFloat, leftEdge: CGFloat? = nil, rightEdge: CGFloat? = nil) {
        self.notchHeight = notchHeight
        let notchLeft = leftEdge ?? screenFrame.midX - 52
        let notchRight = rightEdge ?? screenFrame.midX + 52
        notchWidth = max(60, notchRight - notchLeft)
        let width = min(1_040, screenFrame.width * 0.82)
        let height = min(714, screenFrame.height * 0.69)
        let top = screenFrame.maxY
        frame = NSRect(x: (notchLeft + notchRight - width) / 2, y: top - height, width: width, height: height)
    }

    static let agentButtonWidth: CGFloat = 27
    static let agentSwitcherHeight: CGFloat = 24
    static let projectPickerWidth: CGFloat = 160

    func agentSwitcherFrame(count: Int, hasProjectPicker: Bool = false) -> NSRect {
        let naturalWidth = CGFloat(count) * Self.agentButtonWidth
        let width = hasProjectPicker && !fitsBesideNotch(width: naturalWidth)
            ? min(naturalWidth, max(0, projectPickerFrame().minX - 34)) : naturalWidth
        let height = Self.agentSwitcherHeight
        let y = fitsBesideNotch(width: naturalWidth)
            ? frame.height - (notchHeight + height) / 2
            : frame.height - notchHeight - height - 7
        return NSRect(x: 28, y: y, width: width, height: height)
    }

    func projectPickerFrame() -> NSRect {
        let width = min(Self.projectPickerWidth, max(80, (frame.width - 70) / 3))
        let height = Self.agentSwitcherHeight
        let y = fitsBesideNotch(width: width)
            ? frame.height - (notchHeight + height) / 2
            : frame.height - notchHeight - height - 7
        return NSRect(x: frame.width - width - 28, y: y, width: width, height: height)
    }

    private func fitsBesideNotch(width: CGFloat) -> Bool {
        notchHeight >= Self.agentSwitcherHeight && width + 36 <= (frame.width - notchWidth) / 2
    }

    func terminalFrame(agentCount: Int = 0, hasProjectPicker: Bool = false) -> NSRect {
        let bottom: CGFloat = 62
        let top = frame.height - notchHeight - 12
        let width = CGFloat(agentCount) * Self.agentButtonWidth
        let needsRow = (agentCount > 0 && !fitsBesideNotch(width: width))
            || (hasProjectPicker && projectPickerFrame().minY < frame.height - notchHeight)
        return NSRect(x: 28, y: bottom, width: frame.width - 56,
                      height: top - bottom - (needsRow ? Self.agentSwitcherHeight + 3 : 0))
    }

    func path(progress: CGFloat) -> CGPath {
        let top = frame.height
        let widthProgress = min(1, max(0, progress))
        let compactWidth = max(1, notchWidth - 16)
        let compactBottom = top - max(1, notchHeight - 3)
        let halfWidth = (compactWidth + (frame.width - compactWidth) * widthProgress) / 2
        let left = frame.width / 2 - halfWidth
        let right = frame.width / 2 + halfWidth
        let bottom = compactBottom + (34 - compactBottom) * progress
        let radius = min((top - bottom) / 2, 12 + 20 * widthProgress)
        let shape = CGMutablePath()
        shape.move(to: CGPoint(x: left, y: top))
        shape.addLine(to: CGPoint(x: right, y: top))
        shape.addLine(to: CGPoint(x: right, y: bottom + radius))
        shape.addQuadCurve(to: CGPoint(x: right - radius, y: bottom),
                           control: CGPoint(x: right, y: bottom))
        shape.addLine(to: CGPoint(x: left + radius, y: bottom))
        shape.addQuadCurve(to: CGPoint(x: left, y: bottom + radius),
                           control: CGPoint(x: left, y: bottom))
        shape.addLine(to: CGPoint(x: left, y: top))
        shape.closeSubpath()
        return shape
    }
}
