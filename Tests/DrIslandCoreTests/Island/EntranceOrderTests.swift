import Foundation
import Testing

@testable import DrIslandCore

@Suite struct EntranceOrderTests {
    @Test func columnByColumnFromTheTop() {
        #expect(EntranceOrder.starts(columns: [3, 2, 1]) == [0, 3, 5])
        #expect(EntranceOrder.starts(columns: [3, 2], leading: 1) == [1, 4])
        #expect(EntranceOrder.starts(columns: [0, 2, 0, 1]) == [0, 0, 2, 2])
        #expect(EntranceOrder.starts(columns: []) == [])
    }

    @Test func oneCardOrTheFirstDoesNotWait() {
        #expect(EntranceOrder.delay(index: 0, count: 8) == 0)
        #expect(EntranceOrder.delay(index: 0, count: 1) == 0)
        #expect(EntranceOrder.delay(index: 3, count: 1) == 0)
    }

    @Test func aFewCardsFollowEachOtherAtTheSamePace() {
        #expect(EntranceOrder.delay(index: 2, count: 5) == 2 * EntranceOrder.step)
    }

    @Test(arguments: [2, 9, 10, 30, 100])
    func theLastNeverStartsLaterThanTheLimit(_ count: Int) {
        let delays = (0..<count).map { EntranceOrder.delay(index: $0, count: count) }
        #expect(delays == delays.sorted())
        #expect(delays.last! <= EntranceOrder.longest + 1e-9)
    }
}
