import Foundation
import Testing

@testable import DrIslandCore

@Suite struct DayBriefingDigestTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Lisbon")!
        return c
    }
    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }
    private func entry(_ kind: PRChange.Kind, _ id: String, at date: Date, occurred: Date? = nil) -> AlertEntry {
        AlertEntry(PRChange(prID: id, ref: id, title: "T", kind: kind, occurredAt: occurred), date: date)
    }

    @Test func eachItemShowsOnlyItsLatestState() {
        let log = [
            entry(.ciPassed, "a", at: at(24, 16)), entry(.ciStarted, "a", at: at(24, 15)), entry(.jiraStatus, "b", at: at(24, 14)),
            entry(.changesRequested, "a", at: at(24, 13)),
        ]
        let digest = DayBriefing.digest(log, since: at(24, 9))
        #expect(digest.map(\.kind) == [.ciPassed, .jiraStatus])
        #expect(DayBriefing.summary(digest) == "1 PRs · 1 Jira")
    }

    @Test func eachItemSaysHowManyEventsItHad() {
        let log = [
            entry(.ciPassed, "a", at: at(24, 16)), entry(.ciStarted, "a", at: at(24, 15)), entry(.jiraStatus, "b", at: at(24, 14)),
            entry(.changesRequested, "a", at: at(24, 8)),
        ]
        #expect(DayBriefing.eventCounts(log, since: at(24, 9)) == ["a": 2, "b": 1])
    }

    @Test func changesNoticedTogetherAreOrderedByWhenTheyHappened() {
        let noticed = at(27, 14)
        let log = [
            entry(.jiraComment, "a", at: noticed, occurred: at(25, 11, 17)), entry(.jiraStatus, "a", at: noticed, occurred: at(25, 11, 18)),
            entry(.jiraStatus, "b", at: noticed, occurred: at(25, 12, 43)),
        ]
        let digest = DayBriefing.digest(log, since: at(24, 21))
        #expect(digest.map(\.prID) == ["b", "a"])
        #expect(digest.last?.kind == .jiraStatus)
    }

    @Test func whatHappenedBeforeTheLastLookButWasNoticedAfterIsStillNews() {
        let log = [entry(.jiraStatus, "a", at: at(27, 14), occurred: at(24, 21))]
        #expect(DayBriefing.digest(log, since: at(24, 22)).count == 1)
    }

    @Test func captionSaysTheDayUnlessItIsToday() {
        let now = at(27, 14)
        func caption(_ entry: AlertEntry) -> String { DayBriefing.caption(entry, now: now, calendar: calendar) }
        #expect(caption(entry(.approved, "a", at: at(27, 9, 5))) == "09:05")
        #expect(caption(entry(.approved, "a", at: at(26, 16, 56))) == "ontem 16:56")
        let older = caption(entry(.jiraStatus, "a", at: now, occurred: at(25, 11, 18)))
        #expect(older.hasPrefix("25") && older.hasSuffix("11:18"))
    }

    @Test func theLogKeepsWhenItHappened() {
        let change = PRChange(prID: "a", ref: "a", title: "T", kind: .jiraStatus, occurredAt: at(25, 11))
        let log = AlertLog.decode(AlertLog.encode(AlertLog.appending([change], to: [], now: at(27, 14))))
        #expect(log.first?.occurredAt == at(25, 11))
        #expect(log.first?.date == at(27, 14))
    }

    @Test func entriesFromOlderVersionsStillDecode() {
        let json =
            #"[{"id":"707BFD7E-E6DD-480E-AB98-A5789F6B0B99","date":0,"kind":"merged","prID":"a","ref":"a","message":"m"}]"#
        #expect(AlertLog.decode(json).first?.occurredAt == nil)
        #expect(AlertLog.decode(json).count == 1)
    }
}
