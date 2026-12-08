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

public enum Layout: Equatable, Sendable, CaseIterable {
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

public func nudge(_ frame: CGRect, dx: Int, dy: Int, in visible: CGRect) -> CGRect {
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
