import Testing

@testable import DrIslandCore

@Suite struct SessionsPollingTests {
    @Test func onlyWithTheCardInTheIsland() {
        #expect(SessionsPolling.isNeeded(option: true, hidden: false, island: true))
        #expect(!SessionsPolling.isNeeded(option: false, hidden: false, island: true))
        #expect(!SessionsPolling.isNeeded(option: true, hidden: true, island: true))
        #expect(!SessionsPolling.isNeeded(option: true, hidden: false, island: false))
    }

    @Test func fasterWhileItIsLookedAt() {
        #expect(SessionsPolling.interval(islandOpen: true, failures: 0) == 3)
        #expect(SessionsPolling.interval(islandOpen: false, failures: 0) == 9)
    }

    @Test func failuresSpaceTheReadings() {
        #expect((0...5).map { SessionsPolling.interval(islandOpen: false, failures: $0) } == [9, 18, 36, 60, 60, 60])
        #expect(SessionsPolling.interval(islandOpen: false, failures: 5000) == 60)
    }
}
