import DrIslandCore
import SwiftUI

/// The island's second page: the sprint's numbers on top, then its charts, the project's bugs and the board's velocity, each with its conclusion,
/// and, always in sight under them, the buttons that copy the daily and the sprint's retro. Jira is read-only.
struct ManagementPage: View {
    let store: ManagementStore
    let columns: Int
    /// The room the cards get; they scroll when they do not fit.
    let gridHeight: CGFloat
    @Environment(\.islandMetrics) private var metrics

    /// Everything but the cards: what is above them, the row of copy buttons under them and the gaps.
    nonisolated static func chromeHeight(columns: Int, metrics m: IslandMetrics) -> CGFloat {
        IslandLayout.managementHeader(m) + CGFloat(m.cardGap) + ManagementKPIs.height(columns: columns, metrics: m) + CGFloat(m.cardGap)
            + CGFloat(m.cardGap) + IslandLayout.managementActions(m)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: CGFloat(metrics.cardGap)) {
            ManagementHeader(store: store)
            ManagementKPIs(store: store, columns: columns)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: CGFloat(metrics.cardGap)) {
                    ManagementCharts(store: store, columns: columns)
                    ManagementInsights(store: store, columns: columns)
                }
            }
            .frame(height: gridHeight, alignment: .top)
            // Under the scroll, so they are always in reach.
            ManagementCopyButtons(store: store)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}
