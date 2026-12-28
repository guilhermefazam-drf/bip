import Foundation
import Testing

@testable import DrIslandCore

@Suite struct SessionTextTests {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    private func entry(
        _ state: AgentSession.State, name: String? = "Fix login", reason: AgentSession.Reason? = nil, ago: Double?
    ) -> SessionEntry {
        SessionEntry(
            session: AgentSession(
                id: "a", project: "shop", name: name, state: state, reason: reason, startedAt: now, pid: 1, attachID: nil),
            since: ago.map { now.addingTimeInterval(-$0) })
    }

    @Test func theTimeIsShort() {
        func time(_ ago: Double) -> String? { SessionText.time(since: now.addingTimeInterval(-ago), now: now) }
        #expect([-5, 0, 59].map(time) == ["agora", "agora", "agora"])
        #expect([60, 3599, 3600, 86_399, 86_400].map(time) == ["1 min", "59 min", "1 h", "23 h", "1 d"])
        #expect(SessionText.time(since: nil, now: now) == nil)
    }

    @Test func whoWaitsComesBeforeWhoWorks() {
        #expect(SessionText.summary(waiting: 1, working: 3) == "1 à tua espera")
        #expect(SessionText.summary(waiting: 0, working: 3) == "3 a trabalhar")
        #expect(SessionText.summary(waiting: 0, working: 0) == nil)
    }

    @Test func whatDidNotFitIsCounted() {
        #expect([0, 1, 2].map(SessionText.hidden) == [nil, "+1 não listada", "+2 não listadas"])
    }

    @Test func theRowIsReadWhole() {
        #expect(
            SessionText.spoken(entry(.waiting, reason: .permission, ago: 120), now: now)
                == "shop, Fix login, à tua espera, há 2 min, Pede autorização")
        #expect(SessionText.spoken(entry(.working, ago: 5), now: now) == "shop, Fix login, a trabalhar, agora")
        #expect(SessionText.spoken(entry(.done, name: nil, ago: nil), now: now) == "shop, terminou")
    }
}
