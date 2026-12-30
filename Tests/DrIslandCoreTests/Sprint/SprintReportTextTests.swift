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
}
