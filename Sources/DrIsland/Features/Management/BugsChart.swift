import Charts
import DrIslandCore
import SwiftUI

/// Bugs created rising above the line in red and resolved hanging below it in green, week by week, on one scale. The latest
/// week (or the hovered one) is fully lit, glows and carries its counts. Hovering a week shows its numbers.
struct BugsChart: View {
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    let weeks: [BugWeek]
    @State private var hovered: Date?

    var body: some View {
        let top = ChartScale.nice(maxValue: Double(weeks.map { max($0.created, $0.resolved) }.max() ?? 0), ticks: 2).top
        let gap = top * 0.025  // a hairline of air either side of the baseline
        let selected = hovered.flatMap(nearest)
        Chart {
            ForEach(weeks) { week in
                let lit = week.id == (selected?.id ?? weeks.last?.id)
                if week.created > 0 {
                    BarMark(
                        x: .value("Semana", week.start, unit: .weekOfYear), yStart: .value("Base", gap),
                        yEnd: .value("Criados", Double(week.created) + gap), width: .fixed(18)
                    )
                    .foregroundStyle(Self.createdColor(palette, lit: lit))
                    .cornerRadius(5)
                    .glow(Color(palette.red), palette, radius: lit ? 5 : 0)
                    .annotation(position: .top, spacing: 3) {
                        if lit { Text("\(week.created)").font(.system(size: metrics.type(10), weight: .semibold)) }
                    }
                }
                if week.resolved > 0 {
                    BarMark(
                        x: .value("Semana", week.start, unit: .weekOfYear), yStart: .value("Base", -gap),
                        yEnd: .value("Resolvidos", -Double(week.resolved) - gap), width: .fixed(18)
                    )
                    .foregroundStyle(Self.resolvedColor(palette, lit: lit))
                    .cornerRadius(5)
                    .glow(Color(palette.green), palette, radius: lit ? 5 : 0)
                    .annotation(position: .bottom, spacing: 3) {
                        if lit { Text("\(week.resolved)").font(.system(size: metrics.type(10), weight: .semibold)) }
                    }
                }
            }
            RuleMark(y: .value("Base", 0)).foregroundStyle(Color(palette.text).opacity(0.14)).lineStyle(StrokeStyle(lineWidth: 1))
            if let week = selected {
                RuleMark(x: .value("Semana", week.start, unit: .weekOfYear))
                    .foregroundStyle(.clear)
                    .annotation(
                        position: week.start < midWeek ? .trailing : .leading, alignment: .center, spacing: 14,
                        overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
                    ) {
                        ChartTooltip(
                            title: "Semana de " + week.start.formatted(.dateTime.day().month(.abbreviated)),
                            lines: [
                                .init(label: "Criados", value: "\(week.created)", color: Self.createdColor(palette, lit: true)),
                                .init(label: "Resolvidos", value: "\(week.resolved)", color: Self.resolvedColor(palette, lit: true)),
                                .init(
                                    label: "Saldo", value: (week.created > week.resolved ? "+" : "") + "\(week.created - week.resolved)",
                                    color: Color(palette.textTertiary)),
                            ])
                    }
            }
        }
        .chartYScale(domain: -(top * 1.2)...(top * 1.2))
        .chartLegend(.hidden)
        .chartXAxis {
            AxisMarks(values: .stride(by: .weekOfYear, count: 2)) {
                AxisValueLabel(format: .dateTime.day().month(.twoDigits)).font(.system(size: metrics.type(9))).foregroundStyle(
                    Color(palette.textTertiary))
            }
        }
        .chartYAxis(.hidden)
        .chartHover($hovered)
        .accessibilityElement()
        .accessibilityLabel("Bugs criados e resolvidos por semana, nas últimas \(weeks.count) semanas")
    }

    private static func createdColor(_ palette: IslandPalette, lit: Bool) -> Color {
        Color(palette.red).opacity(lit ? 1 : 0.65)
    }
    private static func resolvedColor(_ palette: IslandPalette, lit: Bool) -> Color {
        Color(palette.green).opacity(lit ? 1 : ChartGlow.dimmed)
    }

    private var midWeek: Date {
        guard let first = weeks.first?.start, let last = weeks.last?.start else { return Date() }
        return first.addingTimeInterval(last.timeIntervalSince(first) / 2)
    }

    /// The week whose middle is closest to the pointer.
    private func nearest(to date: Date) -> BugWeek? {
        weeks.min {
            abs($0.start.addingTimeInterval(3.5 * 86_400).timeIntervalSince(date))
                < abs($1.start.addingTimeInterval(3.5 * 86_400).timeIntervalSince(date))
        }
    }
}
