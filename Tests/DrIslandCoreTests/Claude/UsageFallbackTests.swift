import Foundation
import Testing

@testable import DrIslandCore

@Suite struct UsageFallbackTests {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    private func official(ago: Double = 300, resetsIn: Double? = 3600, readAgo: Double? = nil) -> Bool {
        UsageFallback.official(
            UsageWindow(utilization: 50, resetsAt: resetsIn.map { now.addingTimeInterval($0) }),
            receivedAt: now.addingTimeInterval(-ago), lastRead: readAgo.map { now.addingTimeInterval(-$0) }, now: now) != nil
    }

    @Test func aRecentValueStandsIn() { #expect(official()) }

    @Test func notAfterHalfAnHour() {
        #expect(official(ago: 30 * 60))
        #expect(!official(ago: 30 * 60 + 1))
    }

    @Test func notOnceItsWindowRestarted() {
        #expect(!official(resetsIn: 0))
        #expect(!official(resetsIn: -1))
        #expect(!official(resetsIn: nil))
    }

    /// The last reading that worked is not replaced by something older.
    @Test func onlyWhenNewerThanTheLastReading() {
        #expect(official(ago: 300, readAgo: 600))
        #expect(!official(ago: 300, readAgo: 120))
    }

    @Test func aTimeFarInTheFutureIsRefused() {
        #expect(official(ago: -30))
        #expect(!official(ago: -3600))
    }

    @Test func notBelowTheLastReadingOfTheSameWindow() {
        let now = Date(timeIntervalSince1970: 1_000_000)
        let resets = now + 3600
        func value(_ used: Double, lastResets: Date) -> UsageWindow? {
            UsageFallback.official(
                UsageWindow(utilization: used, resetsAt: resets), receivedAt: now, lastRead: now - 300,
                lastValue: UsageWindow(utilization: 80, resetsAt: lastResets), now: now)
        }
        #expect(value(30, lastResets: resets) == nil)
        #expect(value(30, lastResets: resets + 0.4) == nil)  // the API gives fractions of a second
        #expect(value(80, lastResets: resets) != nil)
        #expect(value(30, lastResets: resets - 18_000) != nil)  // a new window starts low
    }

    @Test func theLabelSaysItsOriginAndAge() {
        #expect(UsageFallback.label(receivedAt: now.addingTimeInterval(-240), now: now) == "valor oficial · há 4 min")
    }

    @Test func aMissingWindowStaysMissing() {
        #expect(UsageFallback.official(nil, receivedAt: now, lastRead: nil, now: now) == nil)
    }
}
