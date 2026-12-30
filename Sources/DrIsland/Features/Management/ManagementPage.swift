import DrIslandCore
import SwiftUI

/// The island's second page: the manager's charts for the sprint, the project's bugs and the board's velocity, each with
/// its conclusion. Jira is read-only.
struct ManagementPage: View {
    let store: ManagementStore
    let columns: Int
    /// The room the cards get; they scroll when they do not fit.
    let gridHeight: CGFloat
    @Environment(\.islandMetrics) private var metrics

    /// Everything above the cards: the strip, the tabs and the gap under each.
    nonisolated static func topHeight(metrics m: IslandMetrics) -> CGFloat {
        2 * (IslandLayout.managementHeader(m) + CGFloat(m.cardGap))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: CGFloat(metrics.cardGap)) {
            ManagementHeader(store: store)
            ManagementTabs(store: store)
            content.frame(height: gridHeight, alignment: .top)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    @ViewBuilder private var content: some View {
        switch store.tab {
        case .sprint:
            ScrollView(.vertical, showsIndicators: false) {
                ManagementCharts(store: store, columns: columns)
            }
        case .daily: DailyTab(store: store, height: gridHeight)
        case .reviews: ReviewsTab(store: store, height: gridHeight)
        case .closing: ClosingTab(store: store, height: gridHeight)
        }
    }
}
