import DrIslandCore
import SwiftUI

/// What the team takes to its meetings, under the charts: side by side when the island is wide.
struct ManagementReports: View {
    let store: ManagementStore
    let columns: Int
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        let gap = CGFloat(metrics.cardGap)
        let count = columns >= 2 ? 3 : 1
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: gap, alignment: .top), count: count), spacing: gap) {
            DailyCard(store: store)
            ReviewsCard(store: store)
            ClosingCard(store: store)
        }
    }
}
