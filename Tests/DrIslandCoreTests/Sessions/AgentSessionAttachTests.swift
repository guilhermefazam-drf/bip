import Foundation
import Testing

@testable import DrIslandCore

@Suite struct AgentSessionAttachTests {
    private func command(_ id: String?) -> String? {
        AgentSession(
            id: "x", project: "app", name: nil, state: .done, reason: nil, startedAt: .now, pid: nil, attachID: id
        ).attachCommand
    }

    @Test func aBackgroundSessionHasACommand() {
        #expect(command("7c5dcf5d") == "claude attach 7c5dcf5d")
        #expect(command("7c5dcf5d-aa01") == "claude attach 7c5dcf5d-aa01")
    }
    @Test func anInteractiveOneHasNone() { #expect(command(nil) == nil) }

    @Test(arguments: ["", "a b", "a;ls", "a\"b", "a'b", "$(id)", "`id`", "a\nb", "a|b", "../a", "--help", "-", "é1", "１"])
    func anythingAShellCouldReadIsRefused(_ id: String) { #expect(command(id) == nil) }
}
