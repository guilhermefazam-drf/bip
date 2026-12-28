import Foundation
import Testing

@testable import DrIslandCore

@Suite struct ProcessAncestryTests {
    private func closest(_ pid: Int32, parents: [Int32: Int32], apps: [Int32: String]) -> String? {
        ProcessAncestry.closest(to: pid, parent: { parents[$0] }, match: { apps[$0] })
    }

    @Test func findsTheAppAboveTheShell() {
        #expect(closest(40, parents: [40: 30, 30: 20, 20: 1], apps: [20: "Terminal"]) == "Terminal")
    }
    @Test func theClosestAppWins() {
        #expect(closest(40, parents: [40: 30, 30: 20], apps: [30: "Editor", 20: "Terminal"]) == "Editor")
    }
    @Test func withoutAnAppThereIsNone() {
        #expect(closest(40, parents: [40: 30, 30: 1], apps: [1: "launchd"]) == nil)
    }
    @Test func aLoopEnds() {
        #expect(closest(40, parents: [40: 30, 30: 40], apps: [:]) == nil)
    }
    @Test func aProcessThatExitedHasNoParent() {
        #expect(closest(40, parents: [:], apps: [20: "Terminal"]) == nil)
    }

    @Test func readsThisProcess() throws {
        let me = getpid()
        #expect(ProcessSampler.parent(of: me) == getppid())
        #expect(try #require(ProcessSampler.startDate(of: me)) <= .now)
        // The one macOS starts first belongs to the system, and still answers.
        #expect(ProcessSampler.parent(of: 1) == nil)
        #expect(ProcessSampler.parent(of: 999_999) == nil)
        #expect(ProcessSampler.startDate(of: 999_999) == nil)
    }
}
