import SwiftUI

/// The cards of the «Gestão» page. Wide: three charts, then the velocity with four insights beside it (two to a column,
/// together as tall as a chart) and the other three under them. Medium: two to a row. Narrow: one under the other.
struct ManagementCards: View {
    let store: ManagementStore
    let columns: Int
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        let gap = CGFloat(metrics.cardGap)
        let insights = ManagementInsight.allCases
        if columns >= 3 {
            VStack(spacing: gap) {
                HStack(alignment: .top, spacing: gap) {
                    BurndownCard(store: store)
                    FlowCard(store: store)
                    BugsCard(side: store.side)
                }
                HStack(alignment: .top, spacing: gap) {
                    VelocityCard(store: store)
                    ForEach(0..<2, id: \.self) { column in
                        VStack(spacing: gap) {
                            card(insights[column])
                            card(insights[column + 2])
                        }
                    }
                }
                HStack(alignment: .top, spacing: gap) {
                    ForEach(insights.dropFirst(4)) { card($0) }
                }
            }
        } else {
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: gap, alignment: .top), count: max(columns, 1)),
                spacing: gap
            ) {
                BurndownCard(store: store)
                FlowCard(store: store)
                BugsCard(side: store.side)
                VelocityCard(store: store)
                ForEach(insights) { card($0) }
            }
        }
    }

    private func card(_ insight: ManagementInsight) -> some View { ManagementInsightCard(store: store, insight: insight) }
}
