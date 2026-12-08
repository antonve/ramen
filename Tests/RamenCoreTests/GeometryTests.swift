import Foundation
import Testing
@testable import RamenCore

@Suite("RamenCore Geometry")
struct GeometryTests {
    @Test("All layouts on a non-zero-origin visible frame")
    func layoutsOnSecondaryDisplay() {
        let visible = CGRect(x: 1440, y: 25, width: 1920, height: 1056)

        #expect(frame(for: .leftThird, in: visible) == CGRect(x: 1440, y: 25, width: 640, height: 1056))
        #expect(frame(for: .middleThird, in: visible) == CGRect(x: 2080, y: 25, width: 640, height: 1056))
        #expect(frame(for: .rightThird, in: visible) == CGRect(x: 2720, y: 25, width: 640, height: 1056))

        #expect(frame(for: .topThird, in: visible) == CGRect(x: 1440, y: 25, width: 1920, height: 352))
        #expect(frame(for: .middleRowThird, in: visible) == CGRect(x: 1440, y: 377, width: 1920, height: 352))
        #expect(frame(for: .bottomThird, in: visible) == CGRect(x: 1440, y: 729, width: 1920, height: 352))

        #expect(frame(for: .leftHalf, in: visible) == CGRect(x: 1440, y: 25, width: 960, height: 1056))
        #expect(frame(for: .rightHalf, in: visible) == CGRect(x: 2400, y: 25, width: 960, height: 1056))
        #expect(frame(for: .topHalf, in: visible) == CGRect(x: 1440, y: 25, width: 1920, height: 528))
        #expect(frame(for: .bottomHalf, in: visible) == CGRect(x: 1440, y: 553, width: 1920, height: 528))

        #expect(frame(for: .fill, in: visible) == visible)
    }

    @Test("Thirds tile exactly with no gaps on odd dimensions")
    func thirdsTileOnOddDimensions() {
        for width in [1441, 1511, 1729, 1001] {
            let visible = CGRect(x: 1440, y: 25, width: CGFloat(width), height: 955)
            let left = frame(for: .leftThird, in: visible)
            let middle = frame(for: .middleThird, in: visible)
            let right = frame(for: .rightThird, in: visible)

            #expect(left.minX == visible.minX)
            #expect(left.maxX == middle.minX)
            #expect(middle.maxX == right.minX)
            #expect(right.maxX == visible.maxX)
            #expect(left.width + middle.width + right.width == visible.width)
        }

        let visible = CGRect(x: 0, y: 37, width: 1512, height: 947)
        let top = frame(for: .topThird, in: visible)
        let middle = frame(for: .middleRowThird, in: visible)
        let bottom = frame(for: .bottomThird, in: visible)

        #expect(top.minY == visible.minY)
        #expect(top.maxY == middle.minY)
        #expect(middle.maxY == bottom.minY)
        #expect(bottom.maxY == visible.maxY)
        #expect(top.height + middle.height + bottom.height == visible.height)
    }

    @Test("flipY matches known values and is its own inverse")
    func flipYKnownAndRoundTrip() {
        let primaryHeight: CGFloat = 1080
        let appKitRect = CGRect(x: 100, y: 200, width: 400, height: 300)
        let expectedAX = CGRect(x: 100, y: 580, width: 400, height: 300)

        let axRect = flipY(appKitRect, primaryHeight: primaryHeight)
        #expect(axRect == expectedAX)
        #expect(flipY(axRect, primaryHeight: primaryHeight) == appKitRect)

        let abovePrimary = CGRect(x: 0, y: 1080, width: 1920, height: 900)
        let flippedAbove = flipY(abovePrimary, primaryHeight: primaryHeight)
        #expect(flippedAbove == CGRect(x: 0, y: -900, width: 1920, height: 900))
        #expect(flipY(flippedAbove, primaryHeight: primaryHeight) == abovePrimary)
    }

    @Test("Nudge moves by one 6x4 cell in each direction")
    func nudgeEachDirection() {
        let visible = CGRect(x: 100, y: 40, width: 1200, height: 800)
        let start = CGRect(x: 500, y: 300, width: 300, height: 200)

        #expect(nudge(start, dx: -1, dy: 0, in: visible) == CGRect(x: 300, y: 300, width: 300, height: 200))
        #expect(nudge(start, dx: 1, dy: 0, in: visible) == CGRect(x: 700, y: 300, width: 300, height: 200))
        #expect(nudge(start, dx: 0, dy: -1, in: visible) == CGRect(x: 500, y: 100, width: 300, height: 200))
        #expect(nudge(start, dx: 0, dy: 1, in: visible) == CGRect(x: 500, y: 500, width: 300, height: 200))
    }

    @Test("Nudge clamps at every edge and pins oversized windows to min edge")
    func nudgeClamping() {
        let visible = CGRect(x: 100, y: 40, width: 1200, height: 800)

        let nearLeft = CGRect(x: 150, y: 300, width: 300, height: 200)
        #expect(nudge(nearLeft, dx: -1, dy: 0, in: visible).origin == CGPoint(x: 100, y: 300))

        let nearRight = CGRect(x: 950, y: 300, width: 300, height: 200)
        #expect(nudge(nearRight, dx: 1, dy: 0, in: visible).origin == CGPoint(x: 1000, y: 300))

        let nearTop = CGRect(x: 500, y: 80, width: 300, height: 200)
        #expect(nudge(nearTop, dx: 0, dy: -1, in: visible).origin == CGPoint(x: 500, y: 40))

        let nearBottom = CGRect(x: 500, y: 600, width: 300, height: 200)
        #expect(nudge(nearBottom, dx: 0, dy: 1, in: visible).origin == CGPoint(x: 500, y: 640))

        let oversized = CGRect(x: 200, y: 100, width: 1500, height: 1000)
        #expect(nudge(oversized, dx: 1, dy: 1, in: visible).origin == CGPoint(x: 100, y: 40))
    }

    @Test("bestScreenIndex prefers center containment, then largest intersection")
    func screenSelection() {
        let screens = [
            CGRect(x: 0, y: 0, width: 1440, height: 900),
            CGRect(x: 1440, y: 0, width: 1920, height: 1080),
        ]

        // Center inside second screen
        #expect(bestScreenIndex(for: CGRect(x: 1500, y: 100, width: 400, height: 300), screenFrames: screens) == 1)

        // Center outside all screens, larger intersection with screen 0
        #expect(bestScreenIndex(for: CGRect(x: -400, y: 100, width: 600, height: 300), screenFrames: screens) == 0)

        // Completely disjoint
        #expect(bestScreenIndex(for: CGRect(x: -1000, y: -1000, width: 100, height: 100), screenFrames: screens) == nil)
    }
}
