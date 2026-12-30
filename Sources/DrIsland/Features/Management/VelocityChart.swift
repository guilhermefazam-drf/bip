import Charts
import DrIslandCore
import SwiftUI

/// A small chart without axes: each sprint as what was planned with what was finished drawn over it, in grey, the latest
/// (or the hovered one) in the text colour, and the average as a dashed line. Hovering a sprint shows its numbers.
struct VelocityChart: View {
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    let result: VelocityResult
    @State private var hovered: String?

    var body: some View {
        let scale = ChartScale.nice(maxValue: result.sprints.map { max($0.planned, $0.completed) }.max() ?? 0)
        let selected = hovered.flatMap { name in result.sprints.first { $0.shortName == name } }
        let latest = result.sprints.last
        Chart {
            ForEach(result.sprints) { sprint in
                let lit = sprint.id == (selected?.id ?? latest?.id)
                // Explicit start and end: two marks on one x would otherwise stack instead of overlapping.
                BarMark(
                    x: .value("Sprint", sprint.shortName), yStart: .value("Base", 0), yEnd: .value("Planeado", sprint.planned),
                    width: .fixed(14)
                )
                .foregroundStyle(Color(palette.surfaceRaised))
                .cornerRadius(4)
                BarMark(
                    x: .value("Sprint", sprint.shortName), yStart: .value("Base", 0), yEnd: .value("Concluído", sprint.completed),
                    width: .fixed(14)
                )
                .foregroundStyle(Color(lit ? palette.text : palette.textTertiary))
                .cornerRadius(4)
            }
            RuleMark(y: .value("Média", result.averageCompleted))
                .foregroundStyle(Color(palette.textSecondary).opacity(0.75))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
            if let sprint = selected {
                let index = result.sprints.firstIndex { $0.id == sprint.id } ?? 0
                RuleMark(x: .value("Sprint", sprint.shortName))
                    .foregroundStyle(.clear)
                    .annotation(
                        position: index < result.sprints.count / 2 ? .trailing : .leading, alignment: .center, spacing: 16,
                        overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
                    ) {
                        ChartTooltip(
                            title: sprint.name,
                            lines: [
                                .init(label: "Planeado", value: Self.format(sprint.planned), color: Color(palette.surfaceRaised)),
                                .init(label: "Concluído", value: Self.format(sprint.completed), color: Color(palette.text)),
                                .init(
                                    label: "Cumprido",
                                    value: sprint.planned > 0 ? "\(Int((sprint.completed / sprint.planned * 100).rounded()))%" : "—",
                                    color: Color(palette.textTertiary)),
                            ])
                    }
            }
        }
        .chartYScale(domain: 0...scale.top)
        .chartLegend(.hidden)
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartHover($hovered)
        .accessibilityElement()
        .accessibilityLabel("Velocity das últimas \(result.sprints.count) sprints, média \(Self.format(result.averageCompleted))")
    }

    static func format(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(0...1))) }
}
