import Charts
import DrIslandCore
import SwiftUI

/// Where the sprint's work is: one bar per status group with its amount at the end, what is in progress lit.
struct FlowBody: View {
    let result: FlowResult
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        let groups = FlowGroup.groups(result.rows)
        let top = groups.map(\.amount).max() ?? 0
        if top == 0 {
            ListNote(text: "Sem tasks nesta sprint")
        } else {
            Chart(groups) { group in
                let lit = group.id == "indeterminate"
                BarMark(x: .value("Peso", group.amount), y: .value("Estado", group.name), height: .ratio(0.6))
                    .cornerRadius(5)
                    .foregroundStyle(group.color(palette))
                    .glow(group.color(palette), palette, radius: lit ? 5 : 0)
                    .annotation(position: .trailing, spacing: 6) {
                        Text(SprintNumber.format(group.amount))
                            .font(.system(size: metrics.type(10.5), weight: .semibold)).monospacedDigit()
                            .foregroundStyle(Color(palette.text))
                    }
            }
            .chartLegend(.hidden)
            .chartXAxis(.hidden)
            .chartXScale(domain: 0...(top * 1.12))
            .chartYScale(domain: FlowGroup.order.map(\.name))
            .chartYAxis {
                AxisMarks(position: .leading) {
                    AxisValueLabel().font(.system(size: metrics.type(10))).foregroundStyle(Color(palette.textSecondary))
                }
            }
            .frame(height: IslandLayout.managementChart(metrics))
            .help(
                groups.compactMap { group in group.days.map { "\(group.name): ~\(SprintNumber.format($0)) d em média" } }
                    .joined(separator: "\n"))
        }
    }
}
