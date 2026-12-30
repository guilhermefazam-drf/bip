import DrIslandCore
import SwiftUI

/// The sprint's balance for the retro: planned against done, what came in, what is left and the bugs along the way.
struct ClosingTab: View {
    let store: ManagementStore
    let height: CGFloat
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandContentHidden) private var contentHidden
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        let snapshot = store.shownSnapshot
        let read = store.side.sprintBugs.flatMap { $0.sprintID == snapshot?.sprint.id ? $0 : nil }
        let unit = store.effectiveUnit
        let closing = snapshot.map {
            SprintDigest.closing($0, unit: unit, bugs: read?.records, now: Date(), calendar: .current)
        }
        // No «Copiar» while the bugs are still being read: the text must say what the screen ends up saying.
        let text = closing.flatMap { closing in
            read == nil ? nil : SprintReportText.closing(closing, unit: unit, sprint: snapshot?.sprint.name ?? "")
        }
        ReportCard(
            title: closing?.isProvisional == true ? "Fecho (provisório)" : "Fecho", icon: "flag.checkered", text: text, height: height
        ) {
            if case .error(let message) = store.status { Pill(message, Color(palette.red)) }
            if let closing {
                ReportSection(title: "Balanço", isEmpty: false) {
                    ForEach(SprintReportText.balance(closing, unit: unit), id: \.self) { line($0) }
                }
                ReportSection(title: SprintReportText.carriedTitle(closing), isEmpty: closing.carried.isEmpty) {
                    ForEach(closing.carried) { ReportTaskRow(item: $0) }
                }
                ReportSection(title: "Bugs durante a sprint", isEmpty: false) {
                    line(read == nil ? "A ler os bugs…" : SprintReportText.bugs(closing))
                }
            } else {
                ListNote(text: ManagementStateMessage.text(for: store))
            }
        }
        .task(id: "\(snapshot?.sprint.id ?? 0) \(contentHidden)") { if !contentHidden { store.loadClosingBugs() } }
    }

    private func line(_ text: String) -> some View {
        Text(text).font(.system(size: CGFloat(metrics.bodySize)).monospacedDigit()).foregroundStyle(Color(palette.text))
    }
}
