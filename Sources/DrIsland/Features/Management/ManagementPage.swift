import DrIslandCore
import SwiftUI

/// The island's second page: the sprint's numbers on top, then its charts, the project's bugs and the board's velocity, each with its conclusion,
/// and under them the daily, the review queue and the sprint's closing. Jira and GitHub are read-only.
struct ManagementPage: View {
    let store: ManagementStore
    let columns: Int
    /// The room the cards get; they scroll when they do not fit.
    let gridHeight: CGFloat
    @Environment(\.islandMetrics) private var metrics

    /// Everything above the cards: the strip and the gap under it.
    nonisolated static func topHeight(columns: Int, metrics m: IslandMetrics) -> CGFloat {
        IslandLayout.managementHeader(m) + CGFloat(m.cardGap) + ManagementKPIs.height(columns: columns, metrics: m) + CGFloat(m.cardGap)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: CGFloat(metrics.cardGap)) {
            ManagementHeader(store: store)
            ManagementKPIs(store: store, columns: columns)
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: CGFloat(metrics.cardGap)) {
                    ManagementCharts(store: store, columns: columns)
                    ManagementReports(store: store, columns: columns)
                }
            }
            .frame(height: gridHeight, alignment: .top)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}
