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

public func nudge(
    _ frame: CGRect,
    dx: Int,
    dy: Int,
    in visible: CGRect,
    displays: [CGRect] = []
) -> CGRect {
    if let target = adjacentDisplay(for: frame, dx: dx, dy: dy, in: visible, displays: displays) {
        let width = min(frame.width, target.width)
        let height = min(frame.height, target.height)

        let x: CGFloat
        let y: CGFloat
        if dx > 0 {
            x = target.minX
            y = min(max(frame.minY, target.minY), target.maxY - height)
        } else if dx < 0 {
            x = target.maxX - width
            y = min(max(frame.minY, target.minY), target.maxY - height)
        } else if dy > 0 {
            x = min(max(frame.minX, target.minX), target.maxX - width)
            y = target.minY
        } else {
            x = min(max(frame.minX, target.minX), target.maxX - width)
            y = target.maxY - height
        }

        return CGRect(x: x, y: y, width: width, height: height)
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

private func adjacentDisplay(
    for frame: CGRect,
    dx: Int,
    dy: Int,
    in visible: CGRect,
    displays: [CGRect]
) -> CGRect? {
    let tolerance: CGFloat = 1
    let isHorizontal = dx != 0 && dy == 0
    let isVertical = dy != 0 && dx == 0
    guard isHorizontal || isVertical else { return nil }

    let isFlush: Bool
    if dx > 0 {
        isFlush = frame.maxX >= visible.maxX - tolerance
    } else if dx < 0 {
        isFlush = frame.minX <= visible.minX + tolerance
    } else if dy > 0 {
        isFlush = frame.maxY >= visible.maxY - tolerance
    } else {
        isFlush = frame.minY <= visible.minY + tolerance
    }
    guard isFlush else { return nil }

    var bestTarget: CGRect?
    var bestOverlap: CGFloat = -1
    var bestMoveGap: CGFloat = .infinity
    var bestPerpGap: CGFloat = .infinity

    for other in displays {
        guard other != visible, !other.isEmpty else { continue }

        let moveGap: CGFloat
        let overlap: CGFloat
        let perpGap: CGFloat

        if dx > 0 {
            guard other.minX >= visible.maxX - tolerance else { continue }
            moveGap = max(0, other.minX - visible.maxX)
            overlap = max(0, min(frame.maxY, other.maxY) - max(frame.minY, other.minY))
            perpGap = max(0, max(frame.minY - other.maxY, other.minY - frame.maxY))
        } else if dx < 0 {
            guard other.maxX <= visible.minX + tolerance else { continue }
            moveGap = max(0, visible.minX - other.maxX)
            overlap = max(0, min(frame.maxY, other.maxY) - max(frame.minY, other.minY))
            perpGap = max(0, max(frame.minY - other.maxY, other.minY - frame.maxY))
        } else if dy > 0 {
            guard other.minY >= visible.maxY - tolerance else { continue }
            moveGap = max(0, other.minY - visible.maxY)
            overlap = max(0, min(frame.maxX, other.maxX) - max(frame.minX, other.minX))
            perpGap = max(0, max(frame.minX - other.maxX, other.minX - frame.maxX))
        } else {
            guard other.maxY <= visible.minY + tolerance else { continue }
            moveGap = max(0, visible.minY - other.maxY)
            overlap = max(0, min(frame.maxX, other.maxX) - max(frame.minX, other.minX))
            perpGap = max(0, max(frame.minX - other.maxX, other.minX - frame.maxX))
        }

        let isBetter: Bool
        if overlap != bestOverlap {
            isBetter = overlap > bestOverlap
        } else if moveGap != bestMoveGap {
            isBetter = moveGap < bestMoveGap
        } else {
            isBetter = perpGap < bestPerpGap
        }

        if isBetter {
            bestTarget = other
            bestOverlap = overlap
            bestMoveGap = moveGap
            bestPerpGap = perpGap
        }
    }

    return bestTarget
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
