import Testing

@testable import DrIslandCore

@Suite struct MemoryPollingTests {
    /// The CPU needs two readings: the second comes right after the first.
    @Test func theSecondReadingComesSoon() {
        #expect(MemoryPolling.interval(readings: 1) == 1)
        #expect(MemoryPolling.interval(readings: 2) == 5)
        #expect(MemoryPolling.interval(readings: 900) == 5)
    }

    /// Without the card or the island nobody could press «Retomar».
    @Test func pausedAppsNeedTheCard() {
        #expect(!MemoryPolling.mustResume(option: true, hidden: false, island: true))
        #expect(MemoryPolling.mustResume(option: false, hidden: false, island: true))
        #expect(MemoryPolling.mustResume(option: true, hidden: true, island: true))
        #expect(MemoryPolling.mustResume(option: true, hidden: false, island: false))
    }
}
