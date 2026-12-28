import Foundation
import Testing

@testable import DrIslandCore

@Suite struct OvershootTests {
    private func size(_ progress: CGFloat, limit: CGFloat = 28) -> CGFloat {
        Overshoot.size(from: 40, to: 500, progress: progress, limit: limit)
    }

    @Test(arguments: [0, 0.25, 0.5, 1] as [CGFloat])
    func upToTheOpenSizeNothingChanges(_ progress: CGFloat) { #expect(size(progress) == 40 + 460 * progress) }

    /// The bounciest spring goes about a third past; a taller island goes further in points.
    @Test(arguments: [1.001, 1.07, 1.3, 2, 10] as [CGFloat])
    func pastItItNeverGoesBeyondTheRoom(_ progress: CGFloat) {
        #expect(size(progress) > 500)
        #expect(size(progress) <= 528)
    }

    @Test func itStartsAtTheSameSpeedAndKeepsGrowing() {
        #expect(abs(size(1.0005) - (40 + 460 * 1.0005)) < 0.01)
        #expect(size(1.02) < size(1.05))
    }

    @Test func withoutRoomItStopsAtTheOpenSize() { #expect(size(1.2, limit: 0) == 500) }

    @Test func closingBelowTheNotchSizeIsLeftAlone() { #expect(size(-0.1) == -6) }
}
