import Foundation
import Testing

@testable import DrIslandCore

@Suite struct UpdatePolicyTests {
    private let now = Date(timeIntervalSince1970: 1_000_000)
    private func ago(_ hours: Double) -> Date { now.addingTimeInterval(-hours * 3600) }

    @Test func aNewInstallIsDue() { #expect(UpdatePolicy.isDue(now: now, checkedAt: nil, triedAt: nil)) }

    /// Also after a restart: both times are stored.
    @Test func onceADayAfterAReadingThatWorked() {
        #expect(!UpdatePolicy.isDue(now: now, checkedAt: ago(23.9), triedAt: ago(23.9)))
        #expect(UpdatePolicy.isDue(now: now, checkedAt: ago(24), triedAt: ago(24)))
    }

    @Test func everyLaunchIsDueWhateverTheLastReading() {
        #expect(UpdatePolicy.isDue(now: now, checkedAt: ago(0.1), triedAt: ago(0.1), atLaunch: true))
    }

    @Test func aFailureIsNotRepeatedWithinTheHour() {
        #expect(!UpdatePolicy.isDue(now: now, checkedAt: nil, triedAt: ago(0.9)))
        #expect(UpdatePolicy.isDue(now: now, checkedAt: nil, triedAt: ago(1)))
    }

    @Test func aTimeInTheFutureCountsAsNever() {
        #expect(UpdatePolicy.isDue(now: now, checkedAt: ago(-48), triedAt: ago(-48)))
    }

    @Test(arguments: [
        ("v1.5.0", "1.4.0", true), ("v1.10.0", "1.9.0", true), ("v1.4.0", "1.4", false), ("v1.3.0", "1.4.0", false),
        ("v1.5.0", "", false), ("nightly", "1.4.0", false),
    ])
    func pendingIsOnlyANewerOne(latest: String, installed: String, expected: Bool) {
        #expect((UpdatePolicy.pending(latest: latest, installed: installed) != nil) == expected)
    }

    @Test func nothingIsPendingWithoutAReading() { #expect(UpdatePolicy.pending(latest: nil, installed: "1.4.0") == nil) }

    @Test func eachVersionIsAnnouncedOnce() throws {
        let release = try #require(Release(tag: "v1.5.0"))
        #expect(UpdatePolicy.shouldAnnounce(release, announced: nil))
        #expect(UpdatePolicy.shouldAnnounce(release, announced: "v1.4.0"))
        #expect(!UpdatePolicy.shouldAnnounce(release, announced: "v1.5.0"))
    }
}
