import Testing

@testable import DrIslandCore

@Suite struct ContainersPollingTests {
    @Test func readsOftenOnlyWhileItWorks() {
        #expect(ContainersPolling.interval(failures: 0) == 5)
        #expect(ContainersPolling.interval(failures: 1) == 10)
        #expect(ContainersPolling.interval(failures: 2) == 20)
        #expect(ContainersPolling.interval(failures: 3) == 40)
        #expect(ContainersPolling.interval(failures: 4) == 60)
        #expect(ContainersPolling.interval(failures: 4000) == 60)
    }

    @Test func looksOftenWhileTheRuntimeOpens() {
        #expect(ContainersPolling.interval(failures: 9, opening: true) == 2)
    }

    @Test func isNeededOnlyWithTheCardInSight() {
        #expect(ContainersPolling.isNeeded(islandOpen: true, option: true, hidden: false))
        #expect(!ContainersPolling.isNeeded(islandOpen: false, option: true, hidden: false))
        #expect(!ContainersPolling.isNeeded(islandOpen: true, option: false, hidden: false))
        #expect(!ContainersPolling.isNeeded(islandOpen: true, option: true, hidden: true))
    }
}
