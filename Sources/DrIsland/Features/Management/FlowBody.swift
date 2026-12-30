import DrIslandCore
import SwiftUI

/// Where the sprint's work is: a bar by status group. The stuck tasks are named in the daily.
struct FlowBody: View {
    let result: FlowResult
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        if result.rows.isEmpty {
            ListNote(text: "Sem tasks nesta sprint")
        } else {
            FlowSegmentBar(groups: FlowGroup.groups(result.rows), height: metrics.room(5))
                .frame(height: IslandLayout.managementChart(metrics))
        }
    }
}
