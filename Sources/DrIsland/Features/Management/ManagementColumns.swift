import DrIslandCore
import SwiftUI

/// The wide page: each chart takes a third of the width, two over a report, and the daily, the longest list, the third column.
struct ManagementColumns: View {
    let store: ManagementStore
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        let gap = CGFloat(metrics.cardGap)
        HStack(alignment: .top, spacing: gap) {
            column {
                BurndownCard(store: store)
                BugsCard(side: store.side)
                ReviewsCard(store: store)
            }
            column {
                FlowCard(store: store)
                VelocityCard(store: store)
                ClosingCard(store: store)
            }
            column {
                // As tall as the other two columns.
                DailyCard(store: store)
                    .environment(
                        \.reportHeight,
                        IslandLayout.managementGrid(columns: 3, metrics: metrics) - CGFloat(metrics.card(0)))
            }
        }
    }

    private func column(@ViewBuilder _ content: () -> some View) -> some View {
        VStack(spacing: CGFloat(metrics.cardGap), content: content).frame(maxWidth: .infinity)
    }
}
