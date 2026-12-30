import Charts
import DrIslandCore
import SwiftUI

/// Where the sprint's work is: a ring by status group, its total in the middle and each group's amount beside it.
struct FlowBody: View {
    let result: FlowResult
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        let groups = FlowGroup.groups(result.rows).filter { $0.amount > 0 }
        if groups.isEmpty {
            ListNote(text: "Sem tasks nesta sprint")
        } else {
            let height = IslandLayout.managementChart(metrics)
            HStack(spacing: 20) {
                Chart(groups) { group in
                    SectorMark(angle: .value("Peso", group.amount), innerRadius: .ratio(0.7), angularInset: 1.5)
                        .cornerRadius(3)
                        .foregroundStyle(group.color(palette))
                }
                .chartLegend(.hidden)
                .frame(width: height, height: height)
                .overlay {
                    Text(SprintNumber.format(groups.map(\.amount).reduce(0, +)))
                        .font(.system(size: metrics.type(20), weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Color(palette.text))
                }
                VStack(spacing: 8) {
                    ForEach(groups) { group in
                        HStack(spacing: 8) {
                            Circle().fill(group.color(palette)).frame(width: 7, height: 7)
                            Text(group.name).foregroundStyle(Color(palette.textSecondary))
                            Spacer(minLength: 8)
                            Text(SprintNumber.format(group.amount)).monospacedDigit().foregroundStyle(Color(palette.text))
                        }
                        .font(.system(size: metrics.bodySize))
                        .islandTip(group.days.map { "~\(SprintNumber.format($0)) d em média" } ?? group.name)
                    }
                }
            }
            .frame(height: height)
            .accessibilityElement(children: .combine)
        }
    }
}
