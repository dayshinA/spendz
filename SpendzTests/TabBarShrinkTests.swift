import CoreGraphics
import Testing
@testable import Spendz

struct TabBarShrinkTests {
    private func shrink(after positions: [CGFloat], end: CGFloat = 1000) -> Bool {
        var shrink = TabBarShrink()
        for position in positions { shrink.scroll(to: position, end: end) }
        return shrink.isShrunk
    }

    @Test func shrinksOnTheWayDownAndGrowsOnTheWayUp() {
        #expect(shrink(after: [0, 10, 40]))
        #expect(!shrink(after: [0, 10, 40, 300, 260]))
    }

    @Test func ignoresASmallWobble() {
        #expect(!shrink(after: [0, 20, 5, 20]))
        #expect(shrink(after: [0, 300, 290, 300, 285]))
    }

    @Test func isFullSizeAtTheTop() {
        #expect(!shrink(after: [0, 30, 10, 0, -40]))
    }

    @Test func staysShrunkWhenTheEndBouncesBack() {
        #expect(shrink(after: [0, 980, 1090, 1000]))
    }

    @Test func aScreenThatFitsNeverShrinksIt() {
        #expect(!shrink(after: [0, 60, 0], end: -200))
    }

    @Test func aScreenOpenedPartWayDownStartsFullSize() {
        #expect(!shrink(after: [500, 510]))
    }
}
