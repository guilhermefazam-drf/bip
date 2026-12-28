import Testing

@testable import DrIslandCore

@Suite struct MemoryRankingTests {
    private func app(_ name: String, _ mb: UInt64, cpu: Double? = 0) -> MemoryApp {
        MemoryApp(
            id: name, name: name, bundlePath: nil, processes: [ProcessIdentity(pid: 2, startedAt: 1)], footprint: mb << 20, cpu: cpu,
            pausedCount: 0, protection: .none)
    }
    private var seven: [MemoryApp] { (1...7).map { app("a\($0)", UInt64($0) * 100) } }

    @Test func theFiveWithMostMemoryFirst() {
        #expect(MemoryRanking.visible(seven).map(\.id) == ["a7", "a6", "a5", "a4", "a3"])
    }

    @Test func whatIsPausedStaysInSight() {
        #expect(MemoryRanking.visible(seven, pinned: ["a1"]).map(\.id) == ["a7", "a6", "a5", "a4", "a3", "a1"])
    }

    /// What slows the Mac down may hold little memory.
    @Test func atMostTwoMoreThatTakeAWholeCore() {
        let busy = [app("b1", 1, cpu: 100), app("b2", 2, cpu: 300), app("b3", 3, cpu: 200), app("b4", 4, cpu: 99)]
        #expect(MemoryRanking.visible(seven + busy).map(\.id) == ["a7", "a6", "a5", "a4", "a3", "b3", "b2"])
    }

    /// With the pointer on the card the rows stay where they are, with new numbers.
    @Test func heldRowsDoNotMove() {
        let held = MemoryRanking.visible([app("a1", 900), app("a3", 10), app("new", 5000)], holding: ["a3", "gone", "a1"])
        #expect(held.map(\.id) == ["a3", "a1"])
        #expect(held.last?.footprint == 900 << 20)
        #expect(MemoryRanking.visible(seven, holding: []).count == 5)
    }

    @Test func equalMemoryKeepsOneOrder() {
        let twins = [app("b", 100), app("a", 100)]
        #expect(MemoryRanking.visible(twins).map(\.id) == ["a", "b"])
        #expect(MemoryRanking.visible(twins.reversed()).map(\.id) == ["a", "b"])
    }
}
