import DrIslandCore
import SwiftUI

/// The four chart cards of the «Gestão» page: two by two when the island has room, one under the other when narrow.
struct ManagementCharts: View {
    let store: ManagementStore
    let columns: Int
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        let gap = CGFloat(metrics.cardGap)
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: gap, alignment: .top), count: columns >= 2 ? 2 : 1),
            spacing: gap
        ) {
            BurndownCard(store: store)
            FlowCard(store: store)
            BugsCard(side: store.side)
            VelocityCard(store: store)
        }
    }
}
