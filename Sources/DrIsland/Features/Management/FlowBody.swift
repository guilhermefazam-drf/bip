import DrIslandCore
import SwiftUI

/// The segmented bar and the tasks stuck the longest, as many as fit in the card.
struct FlowBody: View {
    let result: FlowResult
    @Environment(\.islandMetrics) private var metrics

    private var barHeight: CGFloat { metrics.room(5) }

    var body: some View {
        if result.rows.isEmpty {
            ListNote(text: "Sem tasks nesta sprint")
        } else {
            VStack(alignment: .leading, spacing: 8) {
                FlowSegmentBar(groups: FlowGroup.groups(result.rows), height: barHeight)
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(result.stuck.prefix(rowsThatFit)) { FlowStuckRow(task: $0) }
                }
            }
        }
    }

    private var rowsThatFit: Int {
        let room = IslandLayout.managementChart(metrics) - barHeight - 8
        return max(Int((room + 2) / (FlowStuckRow.height(metrics) + 2)), 0)
    }
}
