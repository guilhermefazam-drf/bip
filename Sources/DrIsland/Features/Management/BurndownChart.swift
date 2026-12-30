import Charts
import DrIslandCore
import SwiftUI

/// Remaining work as a glowing line over a soft area (`ChartGlow`), the ideal dotted, the days still to come shaded and a
/// dashed forecast to the sprint's last day, amber when work would be left over and green otherwise. The current value and
/// the forecast are written on the chart. Hovering a day shows its numbers.
struct BurndownChart: View {
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    let result: BurndownResult
    /// The sprint's last day, so the chart spans the whole sprint and not only the days so far.
    let end: Date?
    /// What the pace so far leaves open at the end; nil once the sprint has ended.
    let forecast: Double?
    @State private var hovered: Date?

    var body: some View {
        let calendar = Calendar.current
        let points = result.points
        let first = points.first?.date ?? Date(), last = points.last
        let lastDay = max(end.map { calendar.startOfDay(for: $0) } ?? first, last?.date ?? first)
        let today = calendar.startOfDay(for: Date())
        let scale = ChartScale.nice(maxValue: points.map { max($0.scope, $0.remaining, $0.ideal) }.max() ?? 0)
        let accent = Color(palette.accent), ink = Color(palette.text)
        let scopeChanged = points.contains { $0.scope != result.plannedScope }
        let plot = Color(palette.base.first ?? palette.collar)
        let selected = hovered.flatMap(nearest)
        let future = last.map { $0.date < lastDay } ?? false
        Chart {
            if future, let last {
                RectangleMark(
                    xStart: .value("Dia", last.date), xEnd: .value("Dia", lastDay), yStart: .value("Base", 0),
                    yEnd: .value("Topo", scale.top)
                )
                .foregroundStyle(Color(palette.text).opacity(0.035))
            }
            ForEach(points, id: \.date) { point in
                AreaMark(x: .value("Dia", point.date), y: .value("Área", point.remaining))
                    .foregroundStyle(
                        LinearGradient(colors: [accent.opacity(0.4), accent.opacity(0)], startPoint: .top, endPoint: .bottom))
                if scopeChanged {
                    LineMark(x: .value("Dia", point.date), y: .value("Âmbito", point.scope), series: .value("Série", "Âmbito"))
                        .foregroundStyle(Color(palette.textTertiary).opacity(0.8))
                        .lineStyle(StrokeStyle(lineWidth: 1))
                        .interpolationMethod(.stepEnd)
                }
                LineMark(x: .value("Dia", point.date), y: .value("Por fazer", point.remaining), series: .value("Série", "Por fazer"))
                    .foregroundStyle(accent)
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    .glow(accent, palette)
            }
            // The ideal carries on to the last day, where it reaches 0.
            ForEach(idealLine(to: lastDay), id: \.date) { point in
                LineMark(x: .value("Dia", point.date), y: .value("Ideal", point.value), series: .value("Série", "Ideal"))
                    .foregroundStyle(Color(palette.textTertiary))
                    .lineStyle(StrokeStyle(lineWidth: 1, lineCap: .round, dash: [1, 3]))
            }
            if future, let last {
                if scopeChanged {
                    ForEach([last.date, lastDay], id: \.self) { day in
                        LineMark(x: .value("Dia", day), y: .value("Âmbito", last.scope), series: .value("Série", "Âmbito futuro"))
                            .foregroundStyle(Color(palette.textTertiary).opacity(0.8)).lineStyle(StrokeStyle(lineWidth: 1))
                    }
                }
                if let forecast {
                    let tone = Color(forecast >= 0.5 ? palette.amber : palette.green)
                    ForEach([(last.date, last.remaining), (lastDay, forecast)], id: \.0) { day, value in
                        LineMark(x: .value("Dia", day), y: .value("Previsão", value), series: .value("Série", "Previsão"))
                            .foregroundStyle(tone).lineStyle(StrokeStyle(lineWidth: 1.6, lineCap: .round, dash: [4, 3]))
                    }
                    PointMark(x: .value("Dia", lastDay), y: .value("Previsão", forecast))
                        .symbol {
                            Circle().strokeBorder(tone, lineWidth: 1.5).background(Circle().fill(plot)).frame(width: 8, height: 8)
                        }
                        .annotation(position: .top, spacing: 3) {
                            Text("~" + Self.format(forecast.rounded()))
                                .font(.system(size: metrics.type(10), weight: .semibold)).foregroundStyle(tone)
                        }
                }
            }
            if today >= first, today <= lastDay {
                RuleMark(x: .value("Hoje", today))
                    .foregroundStyle(accent.opacity(0.5))
                    .lineStyle(StrokeStyle(lineWidth: 1))
            }
            if let last, selected == nil {
                PointMark(x: .value("Dia", last.date), y: .value("Por fazer", last.remaining))
                    .symbol { dot(ink, ring: plot).glow(accent, palette, radius: 6) }
                    .annotation(position: .top, spacing: 3) {
                        Text("\(Self.format(last.remaining)) hoje")
                            .font(.system(size: metrics.type(10.5), weight: .semibold)).foregroundStyle(ink)
                    }
            }
            if let point = selected {
                RuleMark(x: .value("Dia", point.date))
                    .foregroundStyle(Color(palette.text).opacity(0.2))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .annotation(
                        position: point.date < midpoint(first, lastDay) ? .trailing : .leading, alignment: .center, spacing: 8,
                        overflowResolution: .init(x: .fit(to: .chart), y: .disabled)
                    ) {
                        ChartTooltip(
                            title: point.date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)),
                            lines: [
                                .init(label: "Por fazer", value: Self.format(point.remaining), color: ink),
                                .init(label: "Ideal", value: Self.format(point.ideal), color: Color(palette.textTertiary)),
                                .init(label: "Âmbito", value: Self.format(point.scope), color: Color(palette.textTertiary)),
                            ])
                    }
                PointMark(x: .value("Dia", point.date), y: .value("Por fazer", point.remaining))
                    .symbol { dot(ink, ring: plot) }
            }
        }
        // A little air so the dots at either end are not cut.
        .chartXScale(domain: first...lastDay, range: .plotDimension(startPadding: 6, endPadding: 10))
        .chartYScale(domain: 0...scale.top, range: .plotDimension(startPadding: 2, endPadding: metrics.type(12)))
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) {
                AxisValueLabel(format: .dateTime.day().month(.twoDigits)).font(.system(size: metrics.type(9))).foregroundStyle(
                    Color(palette.textTertiary))
            }
        }
        .chartYAxis(.hidden)
        .chartHover($hovered)
        .accessibilityElement()
        .accessibilityLabel("Burndown da sprint: \(BurndownSummary.doneText(result)), \(BurndownSummary.flaggedText(result))")
    }

    private func dot(_ color: Color, ring: Color) -> some View {
        Circle().fill(color).frame(width: 8, height: 8).background(Circle().fill(ring).padding(-2))
    }

    /// The ideal of each day so far, then 0 on the sprint's last day.
    private func idealLine(to lastDay: Date) -> [(date: Date, value: Double)] {
        var line = result.points.map { (date: $0.date, value: $0.ideal) }
        if let last = line.last, last.date < lastDay { line.append((lastDay, 0)) }
        return line
    }

    private func midpoint(_ a: Date, _ b: Date) -> Date { a.addingTimeInterval(b.timeIntervalSince(a) / 2) }

    private func nearest(to date: Date) -> BurndownPoint? {
        result.points.min { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) }
    }

    static func format(_ value: Double) -> String { value.formatted(.number.precision(.fractionLength(0...1))) }
}
