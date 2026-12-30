import DrIslandCore
import SwiftUI

/// The sprint's balance for the retro: planned against done, what came in, what is left and the bugs along the way.
struct ClosingCard: View {
    let store: ManagementStore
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
            title: closing?.isProvisional == true ? "Fecho (provisório)" : "Fecho", icon: "flag.checkered", text: text
        ) {
            if case .error(let message) = store.status { Pill(message, Color(palette.red)) }
            if let closing {
                ReportSection(title: "Balanço", isEmpty: false) {
                    ForEach(SprintReportText.balance(closing, unit: unit), id: \.self) { line($0) }
                    line(read == nil ? "A ler os bugs…" : "Bugs: " + SprintReportText.bugs(closing))
                }
                ReportSection(title: SprintReportText.carriedTitle(closing), isEmpty: closing.carried.isEmpty) {
                    ForEach(closing.carried.prefix(2)) { ReportTaskRow(item: $0) }
                    if closing.carried.count > 2 {
                        more(closing.carried.dropFirst(2).map(\.key))
                    }
                }
            } else {
                ListNote(text: ManagementStateMessage.text(for: store))
            }
        }
        .task(id: "\(snapshot?.sprint.id ?? 0) \(contentHidden)") { if !contentHidden { store.loadClosingBugs() } }
    }

    /// The text «Copiar» takes has them all.
    private func more(_ keys: [String]) -> some View {
        Text("+\(keys.count) \(keys.count == 1 ? "task" : "tasks")")
            .font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(Color(palette.textTertiary))
            .help(keys.joined(separator: ", "))
    }

    private func line(_ text: String) -> some View {
        Text(text).font(.system(size: CGFloat(metrics.bodySize)).monospacedDigit()).foregroundStyle(Color(palette.text))
    }
}
