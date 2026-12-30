import DrIslandCore
import SwiftUI

/// The four chart cards of the «Gestão» page: three to a row on a wide island, two on a medium one, one under the other when narrow.
struct ManagementCharts: View {
    let store: ManagementStore
    let columns: Int
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        let gap = CGFloat(metrics.cardGap)
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: gap, alignment: .top), count: columns >= 3 ? 3 : max(columns, 1)),
            spacing: gap
        ) {
            BurndownCard(store: store)
            FlowCard(store: store)
            BugsCard(side: store.side)
            VelocityCard(store: store)
        }
    }
}
