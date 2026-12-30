import DrIslandCore
import SwiftUI

/// What changed since the previous working day, ready to read out at the daily or paste into Slack.
struct DailyCard: View {
    let store: ManagementStore
    @Environment(\.islandPalette) private var palette

    var body: some View {
        let snapshot = store.shownSnapshot
        let closed = snapshot?.sprint.state == "closed"
        let daily = snapshot.flatMap { closed ? nil : SprintDigest.daily($0, now: Date(), calendar: .current) }
        ReportCard(
            title: "Daily", icon: "sun.max",
            text: daily.map { SprintReportText.daily($0, sprint: snapshot?.sprint.name ?? "") }
        ) {
            if case .error(let message) = store.status { Pill(message, Color(palette.red)) }
            if let daily {
                section("Concluído \(daily.sinceLabel)", daily.done)
                section("Em curso", daily.inProgress)
                ReportSection(title: "Precisa de atenção", isEmpty: daily.blocked.isEmpty && daily.stuck.isEmpty) {
                    ForEach(daily.blocked) { ReportTaskRow(item: $0, tone: Color(palette.red)) }
                    ForEach(daily.stuck) { ReportTaskRow(item: $0, tone: Color(palette.amber)) }
                }
            } else {
                ListNote(text: closed ? "Sprint fechada: a daily é da sprint ativa" : ManagementStateMessage.text(for: store))
            }
        }
    }

    private func section(_ title: String, _ items: [SprintDigest.Item]) -> some View {
        ReportSection(title: title, isEmpty: items.isEmpty) {
            ForEach(items) { ReportTaskRow(item: $0) }
        }
    }
}
