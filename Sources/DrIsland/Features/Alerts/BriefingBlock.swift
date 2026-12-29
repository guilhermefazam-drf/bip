import AppKit
import DrIslandCore
import SwiftUI

/// «O que mudou desde…»: the PRs and tasks that changed since the last look, one row each, with a count per source and a button to dismiss it.
struct BriefingBlock: View {
    let entries: [AlertEntry]
    /// Events behind each row, by `prID` (`DayBriefing.eventCounts`).
    let counts: [String: Int]
    let since: Date
    let dismiss: () -> Void
    /// The island's cards are in: the rows follow them.
    let shown: Bool
    /// The user's opening speed.
    let speed: Double
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    nonisolated static let maxRows = 5
    nonisolated static func summaryHeight(_ m: IslandMetrics) -> CGFloat { m.room(16) }

    nonisolated static func contentHeight(rows: Int, metrics m: IslandMetrics) -> CGFloat {
        CGFloat(m.cardHeader) + 4 + summaryHeight(m) + 4 + CGFloat(max(rows, 1)) * EntryRow.height(m)
    }

    var body: some View {
        let listed = Array(entries.prefix(Self.maxRows))
        VStack(alignment: .leading, spacing: 4) {
            CardHeader(title: DayBriefing.sinceLabel(since, now: Date()), icon: "sunrise", source: .briefing) {
                Button(action: dismiss) { Text("ok").fontWeight(.semibold).foregroundStyle(Color(palette.info)) }
                    .buttonStyle(.islandPress).pointingHandCursor()
                    .islandTip("Marcar como visto", reads: .hint)
            }
            Text(
                entries.isEmpty
                    ? "Sem novidades"
                    : DayBriefing.summary(entries) + (entries.count > Self.maxRows ? " · \(entries.count - Self.maxRows) mais" : "")
            )
            .font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(Color(palette.textSecondary)).lineLimit(1)
            .frame(height: Self.summaryHeight(metrics), alignment: .leading)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(listed.enumerated()), id: \.element.id) { position, entry in
                    EntryRow(entry: entry, caption: DayBriefing.caption(entry, now: Date()), more: (counts[entry.prID] ?? 1) - 1)
                        .rowAppearance(shown, position, of: listed.count, speed: speed)
                        .rowMotion(position, of: listed.count)
                }
            }
            .animation(RowMotion.list(reduceMotion: reduceMotion), value: listed.map(\.id))
        }
        .frame(height: Self.contentHeight(rows: listed.count, metrics: metrics), alignment: .top)
        .blockCard()
    }
}
