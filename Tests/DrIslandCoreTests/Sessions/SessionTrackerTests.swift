import Foundation
import Testing

@testable import DrIslandCore

@Suite struct SessionTrackerTests {
    private let start = Date(timeIntervalSince1970: 1_000_000)
    private func at(_ seconds: TimeInterval) -> Date { start.addingTimeInterval(seconds) }

    private func session(
        _ id: String, _ state: AgentSession.State, reason: AgentSession.Reason? = nil, startedAt: TimeInterval = 0, pid: Int32? = 1
    ) -> AgentSession {
        AgentSession(
            id: id, project: "shop", name: id, state: state, reason: reason, startedAt: Date(timeIntervalSince1970: startedAt), pid: pid,
            attachID: nil)
    }

    /// Reads `a` in each state at each second; the alerts of every reading.
    private func alerts(_ steps: [(TimeInterval, AgentSession.State)]) -> [[AgentSession.State]] {
        var tracker = SessionTracker()
        return steps.map { tracker.read([session("a", $0.1)], at: at($0.0)).map(\.state) }
    }

    // MARK: First reading

    @Test func theFirstReadingNeverAlerts() {
        var tracker = SessionTracker()
        let alerts = tracker.read([session("a", .waiting), session("b", .failed), session("c", .done)], at: start)
        #expect(alerts.isEmpty)
        #expect(tracker.entries.count == 3)
        #expect(tracker.waitingCount == 1)
    }

    @Test func anEmptyFirstReadingCounts() {
        var tracker = SessionTracker()
        #expect(!tracker.hasRead)
        #expect(tracker.read([], at: start).isEmpty)
        #expect(tracker.read([session("a", .waiting)], at: at(6)).map(\.id) == ["a"])
    }

    // MARK: Time

    @Test func theTimeCountsFromTheChangeThatWasSeen() {
        var tracker = SessionTracker()
        _ = tracker.read([session("a", .working)], at: start)
        #expect(tracker.entries.first?.since == nil)
        _ = tracker.read([session("a", .waiting)], at: at(6))
        #expect(tracker.entries.first?.since == at(6))
        _ = tracker.read([session("a", .waiting)], at: at(12))
        #expect(tracker.entries.first?.since == at(6))
    }

    @Test func aSessionThatOpensLaterHasATime() {
        var tracker = SessionTracker()
        _ = tracker.read([], at: start)
        _ = tracker.read([session("a", .done)], at: at(6))
        #expect(tracker.entries.first?.since == at(6))
    }

    // MARK: Alerts

    @Test func oneAlertPerWait() {
        #expect(
            alerts([(0, .working), (6, .waiting), (12, .waiting), (18, .working), (24, .waiting)]) == [[], [.waiting], [], [], [.waiting]])
    }

    @Test func anotherReasonIsTheSameWait() {
        var tracker = SessionTracker()
        _ = tracker.read([session("a", .waiting, reason: .permission)], at: start)
        #expect(tracker.read([session("a", .waiting, reason: .input)], at: at(6)).isEmpty)
        #expect(tracker.entries.first?.session.reason == .input)
    }

    @Test func onlyLongWorkAlertsWhenItEnds() {
        #expect(alerts([(0, .done), (6, .working), (36, .done)]) == [[], [], []])
        #expect(alerts([(0, .done), (6, .working), (126, .done), (132, .done)]) == [[], [], [.done], []])
        #expect(alerts([(0, .done), (6, .working), (126, .failed)]) == [[], [], [.failed]])
    }

    @Test func aMinuteIsNotMoreThanAMinute() {
        #expect(alerts([(0, .working), (60, .done)]) == [[], []])
        #expect(alerts([(0, .working), (61, .done)]) == [[], [.done]])
    }

    /// Two stretches of 40 s with a question in the middle are not one of 80 s.
    @Test func aWaitStartsTheWorkAgain() {
        #expect(alerts([(0, .working), (40, .waiting), (46, .working), (86, .done)]) == [[], [.waiting], [], []])
    }

    @Test func aWaitThatEndsIsNotWorkThatEnds() {
        #expect(alerts([(0, .working), (120, .waiting), (300, .done)]) == [[], [.waiting], []])
    }

    // MARK: After a pause (screens off, asleep or locked)

    @Test func afterAPauseOnlyNewWaitsAlert() {
        var tracker = SessionTracker()
        _ = tracker.read([session("old", .waiting), session("new", .working), session("ended", .working)], at: start)
        let alerts = tracker.read(
            [session("old", .waiting), session("new", .waiting), session("ended", .done)], at: at(3600), afterPause: true)
        #expect(alerts.map(\.id) == ["new"])
        #expect(tracker.waitingCount == 2)
    }

    // MARK: Order and limit

    @Test func whatNeedsTheUserComesFirst() {
        var tracker = SessionTracker()
        _ = tracker.read([session("a", .done), session("b", .working), session("c", .failed), session("d", .waiting)], at: start)
        #expect(tracker.entries.map(\.id) == ["d", "c", "b", "a"])
        _ = tracker.read([session("a", .waiting), session("b", .working), session("c", .failed), session("d", .waiting)], at: at(6))
        #expect(tracker.entries.map(\.id) == ["a", "d", "c", "b"])
    }

    /// Nothing has changed yet, so the ones opened last come first, whatever the order of the answer.
    @Test func withoutChangesTheNewestComesFirst() {
        let sessions = [session("a", .done, startedAt: 1), session("b", .done, startedAt: 3), session("c", .done, startedAt: 2)]
        for answer in [sessions, sessions.reversed()] {
            var tracker = SessionTracker()
            _ = tracker.read(answer, at: start)
            #expect(tracker.entries.map(\.id) == ["b", "c", "a"])
        }
    }

    @Test func fiveAreShownAndTheRestCounted() {
        var tracker = SessionTracker()
        _ = tracker.read((1...7).map { session("s\($0)", .working) }, at: start)
        #expect(tracker.entries.count == 5)
        #expect(tracker.hiddenCount == 2 && tracker.workingCount == 7)
        _ = tracker.read((1...5).map { session("s\($0)", .working) }, at: at(6))
        #expect(tracker.hiddenCount == 0)
    }

    @Test func aWaitThatDoesNotFitStillCounts() {
        var tracker = SessionTracker()
        _ = tracker.read((1...7).map { session("s\($0)", .waiting) }, at: start)
        #expect(tracker.waitingCount == 7 && tracker.workingCount == 0)
    }

    /// An alert held for a while asks again: also about a wait that did not fit on the card.
    @Test func saysWhoStillWaitsBeyondTheCard() {
        var tracker = SessionTracker()
        #expect(!tracker.isWaiting("s1"))
        _ = tracker.read((1...7).map { session("s\($0)", .waiting) }, at: start)
        #expect((1...7).allSatisfy { tracker.isWaiting("s\($0)") })
        _ = tracker.read([session("s1", .working)], at: at(6))
        #expect(!tracker.isWaiting("s1") && !tracker.isWaiting("s2"))
    }

    // MARK: Leaving

    @Test func aClosedSessionLeavesAtOnce() {
        var tracker = SessionTracker()
        _ = tracker.read([session("a", .waiting), session("b", .working)], at: start)
        _ = tracker.read([session("b", .working)], at: at(6))
        #expect(tracker.entries.map(\.id) == ["b"])
        #expect(tracker.waitingCount == 0)
    }

    @Test(arguments: [AgentSession.State.done, .failed])
    func whatEndedLeavesAfterAnHour(state: AgentSession.State) {
        var tracker = SessionTracker()
        _ = tracker.read([session("a", .working)], at: start)
        _ = tracker.read([session("a", state)], at: at(100))
        _ = tracker.read([session("a", state)], at: at(3699))
        #expect(tracker.entries.count == 1)
        _ = tracker.read([session("a", state)], at: at(3700))
        #expect(tracker.entries.isEmpty)
        #expect(tracker.hiddenCount == 0)
    }

    @Test(arguments: [AgentSession.State.waiting, .working])
    func whatGoesOnStays(state: AgentSession.State) {
        var tracker = SessionTracker()
        _ = tracker.read([session("a", state)], at: start)
        _ = tracker.read([session("a", state)], at: at(50_000))
        #expect(tracker.entries.count == 1)
    }

    /// Ended before the app opened: the hour counts from the first reading.
    @Test func anOpenSessionThatHadEndedStaysForAnHour() {
        var tracker = SessionTracker()
        _ = tracker.read([session("a", .done)], at: start)
        #expect(tracker.entries.count == 1)
        _ = tracker.read([session("a", .done)], at: at(3600))
        #expect(tracker.entries.isEmpty)
    }

    /// `--all` lists the tasks of the last weeks too.
    @Test func oldTasksNeverComeIn() {
        var tracker = SessionTracker()
        let old = [session("a", .done, pid: nil), session("b", .failed, pid: nil)]
        _ = tracker.read(old, at: start)
        _ = tracker.read(old, at: at(6))
        #expect(tracker.entries.isEmpty && tracker.hiddenCount == 0)
        _ = tracker.read([session("c", .done, pid: nil)] + old, at: at(12))
        #expect(tracker.entries.map(\.id) == ["c"])
    }

    /// Without a process it still waits for an answer.
    @Test func anOldTaskThatWaitsIsShown() {
        var tracker = SessionTracker()
        _ = tracker.read([session("a", .waiting, pid: nil)], at: start)
        #expect(tracker.waitingCount == 1 && tracker.entries.count == 1)
    }

    @Test func whatLeftComesBackWhenItChanges() {
        var tracker = SessionTracker()
        _ = tracker.read([session("a", .done), session("b", .done, pid: nil)], at: start)
        _ = tracker.read([session("a", .done), session("b", .done, pid: nil)], at: at(4000))
        #expect(tracker.entries.isEmpty)
        _ = tracker.read([session("a", .working), session("b", .waiting)], at: at(4006))
        #expect(tracker.entries.map(\.id) == ["b", "a"])
    }

    // MARK: From the answer to the alerts

    @Test func aFailedReadingChangesNothing() throws {
        var tracker = SessionTracker()
        func read(_ json: String, _ seconds: TimeInterval) throws -> [String] {
            tracker.read(try AgentSessionParser.parse(Data(json.utf8)), at: at(seconds)).map(\.id)
        }
        func answer(_ status: String) -> String {
            #"[{"pid":7,"cwd":"/x/shop","kind":"interactive","startedAt":1,"status":"\#(status)"}]"#
        }
        #expect(try read(answer("busy"), 0).isEmpty)
        #expect(try read(answer("waiting"), 6) == ["7-1"])
        let before = tracker
        #expect(throws: AgentSessionParser.UnknownFormat.self) { try read("oops", 12) }
        #expect(tracker == before)
        #expect(try read(answer("waiting"), 18).isEmpty)
        #expect(tracker.waitingCount == 1)
        #expect(tracker.entries.first?.since == at(6))
        #expect(try read(answer("busy"), 24).isEmpty)
        #expect(try read(answer("idle"), 100) == ["7-1"])
        #expect(try read("[]", 106).isEmpty)
        #expect(tracker.entries.isEmpty)
    }
}
