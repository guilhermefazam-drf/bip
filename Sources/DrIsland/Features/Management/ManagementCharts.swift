import DrIslandCore
import SwiftUI

/// The four chart cards of the «Gestão» page: in one row when the island has three columns, two by two with two, one
/// under the other when it is narrow.
struct ManagementCharts: View {
    let store: ManagementStore
    let columns: Int
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        let gap = CGFloat(metrics.cardGap)
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: gap, alignment: .top), count: columns >= 3 ? 4 : max(columns, 1)),
            spacing: gap
        ) {
            BurndownCard(store: store)
            FlowCard(store: store)
            BugsCard(side: store.side)
            VelocityCard(store: store)
        }
    }
}
