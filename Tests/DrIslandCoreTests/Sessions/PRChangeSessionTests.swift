import Foundation
import Testing

@testable import DrIslandCore

@Suite struct PRChangeSessionTests {
    private func change(_ state: AgentSession.State, name: String? = "Fix login") -> PRChange? {
        PRChange(
            session: AgentSession(
                id: "7-1", project: "shop", name: name, state: state, reason: nil, startedAt: .now, pid: 7, attachID: nil))
    }

    @Test func eachStateHasItsAlert() {
        #expect(change(.waiting) == PRChange(prID: "7-1", ref: "shop", title: "Fix login", kind: .sessionWaiting))
        #expect(change(.done)?.kind == .sessionDone)
        #expect(change(.failed)?.kind == .sessionFailed)
        #expect(change(.working) == nil)
    }

    @Test func aSessionMayHaveNoName() { #expect(change(.waiting, name: nil)?.title == "") }
}
