import DrIslandCore
import SwiftUI

/// What changed since the previous working day, ready to read out at the daily or paste into Slack.
struct DailyTab: View {
    let store: ManagementStore
    let height: CGFloat
    @Environment(\.islandPalette) private var palette

    var body: some View {
        let snapshot = store.snapshot.flatMap { $0.sprint.boardID == store.selectedBoard ? $0 : nil }
        let closed = snapshot?.sprint.state == "closed"
        let daily = snapshot.flatMap { closed ? nil : SprintDigest.daily($0, now: Date(), calendar: .current) }
        ReportCard(
            title: "Daily", icon: "sun.max",
            text: daily.map { SprintReportText.daily($0, sprint: snapshot?.sprint.name ?? "") }, height: height
        ) {
            if case .error(let message) = store.status { Pill(message, Color(palette.red)) }
            if let daily {
                section("Concluído \(daily.sinceLabel)", daily.done)
                section("Em curso", daily.inProgress)
                section("Parado há 3 ou mais dias", daily.stuck, tone: Color(palette.amber))
                section("Bloqueado", daily.blocked, tone: Color(palette.red))
            } else {
                ListNote(text: closed ? "Sprint fechada: a daily é da sprint ativa" : ManagementStateMessage.text(for: store))
            }
        }
    }

    private func section(_ title: String, _ items: [SprintDigest.Item], tone: Color? = nil) -> some View {
        ReportSection(title: title, isEmpty: items.isEmpty) {
            ForEach(items) { ReportTaskRow(item: $0, tone: tone) }
        }
    }
}
