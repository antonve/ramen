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

    @Test("Spanned thirds share edges with the single thirds")
    func spannedThirdsMatchThirds() {
        for width in [1441, 1511, 1729, 1001] {
            let visible = CGRect(x: 1440, y: 25, width: CGFloat(width), height: 955)
            let left = frame(for: .leftThird, in: visible)
            let middle = frame(for: .middleThird, in: visible)
            let right = frame(for: .rightThird, in: visible)

            #expect(frame(for: .columns(0...1), in: visible) == left.union(middle))
            #expect(frame(for: .columns(1...2), in: visible) == middle.union(right))
            #expect(frame(for: .columns(0...2), in: visible) == visible)
            #expect(frame(for: .columns(1...1), in: visible) == middle)
        }

        let visible = CGRect(x: 0, y: 37, width: 1512, height: 947)
        let top = frame(for: .topThird, in: visible)
        let middle = frame(for: .middleRowThird, in: visible)
        let bottom = frame(for: .bottomThird, in: visible)

        #expect(frame(for: .rows(0...1), in: visible) == top.union(middle))
        #expect(frame(for: .rows(1...2), in: visible) == middle.union(bottom))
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

    // The real two-display setup: primary with a menu bar, and a portrait display to its left.
    let primary: Display = (CGRect(x: 0, y: 0, width: 2560, height: 1440), CGRect(x: 0, y: 30, width: 2560, height: 1410))
    let portrait: Display = (CGRect(x: -1692, y: -313, width: 1692, height: 3008), CGRect(x: -1692, y: -313, width: 1692, height: 3008))

    @Test("Nudge crosses to the adjacent display only when flush against the edge")
    func nudgeAcrossDisplays() {
        let displays = [primary, portrait]
        let flushLeft = CGRect(x: 0, y: 200, width: 800, height: 600)
        #expect(nudge(flushLeft, dx: -1, dy: 0, in: primary.visible, displays: displays)
            == CGRect(x: -800, y: 200, width: 800, height: 600))

        // Within the 1 pt tolerance on a fractional frame still counts as flush.
        let nearlyFlush = flushLeft.offsetBy(dx: 0.5, dy: 0)
        #expect(nudge(nearlyFlush, dx: -1, dy: 0, in: primary.visible, displays: displays).maxX == 0)

        // Hanging past the edge is not flush: the first press clamps it back.
        let overhanging = flushLeft.offsetBy(dx: -80, dy: 0)
        #expect(nudge(overhanging, dx: -1, dy: 0, in: primary.visible, displays: displays) == flushLeft)

        // Not flush: steps within the display as before.
        let inside = flushLeft.offsetBy(dx: 500, dy: 0)
        #expect(nudge(inside, dx: -1, dy: 0, in: primary.visible, displays: displays).minX == 73)

        // No display beyond the right edge: stays clamped.
        let flushRight = CGRect(x: 1760, y: 200, width: 800, height: 600)
        #expect(nudge(flushRight, dx: 1, dy: 0, in: primary.visible, displays: displays) == flushRight)

        // Back right from the portrait display: a tall window is capped to the primary's usable area.
        let tall = CGRect(x: -1200, y: 0, width: 1200, height: 2400)
        #expect(nudge(tall, dx: 1, dy: 0, in: portrait.visible, displays: displays)
            == CGRect(x: 0, y: 30, width: 1200, height: 1410))
    }

    @Test("Nudge across displays caps size to a smaller target and lands against its near edge")
    func nudgeAcrossToSmallerDisplay() {
        let small: Display = (CGRect(x: -800, y: 100, width: 800, height: 600), CGRect(x: -800, y: 100, width: 800, height: 600))
        let window = CGRect(x: 0, y: 200, width: 1000, height: 800)
        #expect(nudge(window, dx: -1, dy: 0, in: primary.visible, displays: [primary, small])
            == CGRect(x: -800, y: 100, width: 800, height: 600))
    }

    @Test("Nudge crosses vertically to a display above and back down")
    func nudgeAcrossDisplayAbove() {
        let above: Display = (CGRect(x: 0, y: -1080, width: 1920, height: 1080), CGRect(x: 0, y: -1050, width: 1920, height: 1050))
        let displays = [primary, above]
        let flushTop = CGRect(x: 200, y: 30, width: 400, height: 300)
        let up = nudge(flushTop, dx: 0, dy: -1, in: primary.visible, displays: displays)
        #expect(up == CGRect(x: 200, y: -300, width: 400, height: 300))
        #expect(nudge(up, dx: 0, dy: 1, in: above.visible, displays: displays) == flushTop)
    }

    @Test("Nudge across displays skips displays that do not touch the edge")
    func nudgeAcrossSkipsFarDisplay() {
        let middle: Display = (CGRect(x: 2560, y: 0, width: 1920, height: 1080), CGRect(x: 2560, y: 30, width: 1920, height: 1050))
        let far: Display = (CGRect(x: 4480, y: 0, width: 2560, height: 1440), CGRect(x: 4480, y: 30, width: 2560, height: 1410))
        let low = CGRect(x: 2160, y: 1100, width: 400, height: 300)
        #expect(nudge(low, dx: 1, dy: 0, in: primary.visible, displays: [primary, far, middle])
            == CGRect(x: 2560, y: 780, width: 400, height: 300))

        // Touching only at a corner does not count as beyond the edge.
        let corner: Display = (CGRect(x: 2560, y: -1080, width: 1920, height: 1080), CGRect(x: 2560, y: -1050, width: 1920, height: 1050))
        let flushRight = CGRect(x: 2160, y: 30, width: 400, height: 300)
        #expect(nudge(flushRight, dx: 1, dy: 0, in: primary.visible, displays: [primary, corner]) == flushRight)
    }

    @Test("Nudge across displays prefers overlap, then the nearest display beside the window")
    func nudgeAcrossPicksBestCandidate() {
        let upper: Display = (CGRect(x: 2560, y: 0, width: 1920, height: 700), CGRect(x: 2560, y: 30, width: 1920, height: 670))
        let lower: Display = (CGRect(x: 2560, y: 700, width: 1920, height: 740), CGRect(x: 2560, y: 700, width: 1920, height: 740))
        let mostlyLower = CGRect(x: 2160, y: 600, width: 400, height: 400)
        for order in [[primary, upper, lower], [primary, lower, upper]] {
            #expect(nudge(mostlyLower, dx: 1, dy: 0, in: primary.visible, displays: order).minY == 700)
        }

        // Neither overlaps: the one nearer beside the window wins over one further away.
        let nearBelow: Display = (CGRect(x: 2560, y: 1000, width: 1920, height: 400), CGRect(x: 2560, y: 1000, width: 1920, height: 400))
        let farBelow: Display = (CGRect(x: 2560, y: 1400, width: 1920, height: 40), CGRect(x: 2560, y: 1400, width: 1920, height: 40))
        let high = CGRect(x: 2160, y: 100, width: 400, height: 300)
        for order in [[primary, nearBelow, farBelow], [primary, farBelow, nearBelow]] {
            #expect(nudge(high, dx: 1, dy: 0, in: primary.visible, displays: order).minY == 1000)
        }
    }

    @Test("adjacentDisplay finds the display touching the given side")
    func adjacentDisplayLookup() {
        let above: Display = (CGRect(x: 0, y: -1080, width: 1920, height: 1080), CGRect(x: 0, y: -1050, width: 1920, height: 1050))
        let displays = [primary, portrait, above]
        let leftHalf = frame(for: .leftHalf, in: primary.visible)
        #expect(adjacentDisplay(to: leftHalf, dx: -1, dy: 0, in: primary.visible, displays: displays) == portrait.visible)
        #expect(adjacentDisplay(to: leftHalf, dx: 1, dy: 0, in: primary.visible, displays: displays) == nil)
        #expect(adjacentDisplay(to: leftHalf, dx: 0, dy: -1, in: primary.visible, displays: displays) == above.visible)
        #expect(adjacentDisplay(to: leftHalf, dx: 1, dy: 0, in: portrait.visible, displays: displays) == primary.visible)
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
