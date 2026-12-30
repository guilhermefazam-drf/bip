import Foundation
import Testing

@testable import DrIslandCore

@Suite struct SprintReportTextTests {
    private func item(_ key: String, _ summary: String, days: Double? = nil) -> SprintDigest.Item {
        SprintDigest.Item(key: key, summary: summary, statusName: "Em curso", days: days)
    }

    @Test func dailyListsTheFourPartsAndSaysWhichAreEmpty() {
        let daily = SprintDigest.Daily(
            sinceLabel: "desde ontem", done: [item("A-1", "Login")], inProgress: [], stuck: [item("A-2", "Pagamentos", days: 4.2)],
            blocked: [item("A-3", "", days: 1)])
        #expect(
            SprintReportText.daily(daily, sprint: "SPRINT #18") == """
                *Daily · SPRINT #18*

                *Concluído desde ontem*
                • A-1 Login

                *Em curso*
                • nada

                *Parado há 3 ou mais dias*
                • A-2 Pagamentos (Em curso, há 4 d)

                *Bloqueado*
                • A-3 (Em curso, há 1 d)
                """)
    }

    @Test func titlesCannotBreakTheListOrPingTheChannel() {
        let daily = SprintDigest.Daily(
            sinceLabel: "desde ontem", done: [item("A-1", "avisar @channel\ne @here")], inProgress: [], stuck: [], blocked: [])
        let text = SprintReportText.daily(daily, sprint: "S")
        #expect(text.contains("• A-1 avisar @\u{200B}channel e @\u{200B}here"))
    }

    @Test func closingSaysPlannedAgainstDoneCarriedOverAndBugs() {
        var closing = SprintDigest.Closing(
            planned: 33, completed: 18, added: 2, carried: [item("A-2", "Pagamentos")], bugsCreated: 3, bugsResolved: 2,
            isProvisional: false)
        #expect(
            SprintReportText.closing(closing, unit: .points, sprint: "SPRINT #18") == """
                *Fecho · SPRINT #18*

                *Balanço*
                • 33 pts planeados, 18 concluídos (55%)
                • 2 pts entraram depois do início

                *Transitou*
                • A-2 Pagamentos

                *Bugs durante a sprint*
                • 3 criados, 2 resolvidos
                """)
        closing.isProvisional = true
        closing.added = 0
        closing.bugsCreated = nil
        let text = SprintReportText.closing(closing, unit: .tasks, sprint: "S")
        #expect(text.hasPrefix("*Fecho · S (provisório)*"))
        #expect(text.contains("• 33 tasks planeadas, 18 concluídas (55%)\n• nada entrou depois do início"))
        #expect(text.contains("*Por concluir*"))
        #expect(text.contains("• não foi possível ler os bugs"))
    }
}
