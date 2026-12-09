import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

public struct UnitRect: Equatable, Sendable {
    public let x: CGFloat
    public let y: CGFloat
    public let width: CGFloat
    public let height: CGFloat

    public init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }
}

public enum Layout: Equatable, Sendable {
    case leftThird
    case middleThird
    case rightThird
    case topThird
    case middleRowThird
    case bottomThird
    case leftHalf
    case rightHalf
    case topHalf
    case bottomHalf
    case fill
    /// Adjacent thirds spanned together, numbered 0...2 from the left or top.
    case columns(ClosedRange<Int>)
    case rows(ClosedRange<Int>)

    public var unitRect: UnitRect {
        switch self {
        case .leftThird:
            return UnitRect(x: 0, y: 0, width: 1.0 / 3.0, height: 1)
        case .middleThird:
            return UnitRect(x: 1.0 / 3.0, y: 0, width: 1.0 / 3.0, height: 1)
        case .rightThird:
            return UnitRect(x: 2.0 / 3.0, y: 0, width: 1.0 / 3.0, height: 1)
        case .topThird:
            return UnitRect(x: 0, y: 0, width: 1, height: 1.0 / 3.0)
        case .middleRowThird:
            return UnitRect(x: 0, y: 1.0 / 3.0, width: 1, height: 1.0 / 3.0)
        case .bottomThird:
            return UnitRect(x: 0, y: 2.0 / 3.0, width: 1, height: 1.0 / 3.0)
        case .leftHalf:
            return UnitRect(x: 0, y: 0, width: 0.5, height: 1)
        case .rightHalf:
            return UnitRect(x: 0.5, y: 0, width: 0.5, height: 1)
        case .topHalf:
            return UnitRect(x: 0, y: 0, width: 1, height: 0.5)
        case .bottomHalf:
            return UnitRect(x: 0, y: 0.5, width: 1, height: 0.5)
        case .fill:
            return UnitRect(x: 0, y: 0, width: 1, height: 1)
        case .columns(let thirds):
            return UnitRect(x: CGFloat(thirds.lowerBound) / 3.0, y: 0, width: CGFloat(thirds.count) / 3.0, height: 1)
        case .rows(let thirds):
            return UnitRect(x: 0, y: CGFloat(thirds.lowerBound) / 3.0, width: 1, height: CGFloat(thirds.count) / 3.0)
        }
    }
}

public func frame(for unit: UnitRect, in visible: CGRect) -> CGRect {
    let minX = (visible.minX + visible.width * unit.x).rounded()
    let maxX = (visible.minX + visible.width * (unit.x + unit.width)).rounded()
    let minY = (visible.minY + visible.height * unit.y).rounded()
    let maxY = (visible.minY + visible.height * (unit.y + unit.height)).rounded()
    return CGRect(
        x: minX,
        y: minY,
        width: max(0, maxX - minX),
        height: max(0, maxY - minY)
    )
}

public func frame(for layout: Layout, in visible: CGRect) -> CGRect {
    frame(for: layout.unitRect, in: visible)
}

public func flipY(_ rect: CGRect, primaryHeight: CGFloat) -> CGRect {
    CGRect(
        x: rect.minX,
        y: primaryHeight - rect.maxY,
        width: rect.width,
        height: rect.height
    )
}

/// A display's full frame and usable frame, in the same coordinates as the window.
public typealias Display = (frame: CGRect, visible: CGRect)

public func nudge(
    _ frame: CGRect,
    dx: Int,
    dy: Int,
    in visible: CGRect,
    displays: [Display] = []
) -> CGRect {
    if dx != 0, let moved = cross(frame, forward: dx > 0, in: visible, displays: displays) {
        return moved
    }
    if dy != 0, let moved = cross(
        swapAxes(frame),
        forward: dy > 0,
        in: swapAxes(visible),
        displays: displays.map { (swapAxes($0.frame), swapAxes($0.visible)) }
    ) {
        return swapAxes(moved)
    }

    let stepX = (visible.width / 6.0).rounded()
    let stepY = (visible.height / 4.0).rounded()

    let rawX = frame.minX + CGFloat(dx) * stepX
    let rawY = frame.minY + CGFloat(dy) * stepY

    let clampedX: CGFloat
    if frame.width >= visible.width {
        clampedX = visible.minX
    } else {
        clampedX = min(max(rawX, visible.minX), visible.maxX - frame.width)
    }

    let clampedY: CGFloat
    if frame.height >= visible.height {
        clampedY = visible.minY
    } else {
        clampedY = min(max(rawY, visible.minY), visible.maxY - frame.height)
    }

    return CGRect(x: clampedX, y: clampedY, width: frame.width, height: frame.height)
}

private func swapAxes(_ r: CGRect) -> CGRect {
    CGRect(x: r.minY, y: r.minX, width: r.height, height: r.width)
}

/// The usable frame of the display touching the window's display on the `dx`/`dy` side, if any.
/// With several, the one overlapping the window's span most wins, then the nearest beside it.
public func adjacentDisplay(to frame: CGRect, dx: Int, dy: Int, in visible: CGRect, displays: [Display]) -> CGRect? {
    if dx != 0 {
        return touchingDisplay(frame, forward: dx > 0, in: visible, displays: displays)
    }
    return touchingDisplay(
        swapAxes(frame),
        forward: dy > 0,
        in: swapAxes(visible),
        displays: displays.map { (swapAxes($0.frame), swapAxes($0.visible)) }
    ).map(swapAxes)
}

/// `adjacentDisplay` along x only.
private func touchingDisplay(_ frame: CGRect, forward: Bool, in visible: CGRect, displays: [Display]) -> CGRect? {
    let tolerance: CGFloat = 1
    guard let screen = displays.first(where: { $0.visible == visible })?.frame else { return nil }
    let screenEdge = forward ? screen.maxX : screen.minX

    // Signed overlap of two vertical spans: negative is the gap between them.
    func overlap(_ a: CGRect, _ b: CGRect) -> CGFloat { min(a.maxY, b.maxY) - max(a.minY, b.minY) }

    // Only displays touching this edge qualify, so a display further along never beats the adjacent one.
    let touching = displays.filter {
        abs((forward ? $0.frame.minX : $0.frame.maxX) - screenEdge) <= tolerance && overlap($0.frame, screen) > 0
    }
    return touching.max(by: { overlap($0.frame, frame) < overlap($1.frame, frame) })?.visible
}

/// Moves a window that is flush against the usable edge onto the display touching that edge,
/// along x only (vertical moves swap axes first). Returns nil when the window should step instead.
private func cross(_ frame: CGRect, forward: Bool, in visible: CGRect, displays: [Display]) -> CGRect? {
    guard abs((forward ? frame.maxX : frame.minX) - (forward ? visible.maxX : visible.minX)) <= 1,
          let target = touchingDisplay(frame, forward: forward, in: visible, displays: displays) else { return nil }

    let width = min(frame.width, target.width)
    let height = min(frame.height, target.height)
    return CGRect(
        x: forward ? target.minX : target.maxX - width,
        y: min(max(frame.minY, target.minY), target.maxY - height),
        width: width,
        height: height
    )
}

public func bestScreenIndex(for windowFrame: CGRect, screenFrames: [CGRect]) -> Int? {
    let center = CGPoint(x: windowFrame.midX, y: windowFrame.midY)
    if let idx = screenFrames.firstIndex(where: { $0.contains(center) }) {
        return idx
    }

    var bestIndex: Int?
    var bestArea: CGFloat = 0
    for (idx, screenFrame) in screenFrames.enumerated() {
        let intersection = screenFrame.intersection(windowFrame)
        guard !intersection.isNull, !intersection.isEmpty else { continue }
        let area = intersection.width * intersection.height
        if area > bestArea {
            bestArea = area
            bestIndex = idx
        }
    }
    return bestIndex
}
