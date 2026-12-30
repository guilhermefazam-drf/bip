import Charts
import DrIslandCore
import SwiftUI

/// Peak session usage for the last 14 days as a line over a soft area, in one quiet colour: each day has a dot in the
/// colour of its level, today's is bigger, ringed and glowing, and the previous week is dimmed for comparison. A day
/// without readings breaks the line.
struct UsageHistoryChart: View {
    let history: [DayUsage]
    /// The amber and red limits (percentages), so each dot has the colour it had that day.
    let amber: Double
    let red: Double
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    private static let dayCount = 14
    /// The first day of this week; the days before it are the previous one.
    private static let thisWeek = 7
    private static let previousWeekOpacity = 0.28

    nonisolated static func contentHeight(_ m: IslandMetrics) -> CGFloat { CGFloat(m.cardHeader) + 6 + IslandLayout.historyContent(m) }

    var body: some View {
        let days = UsageHistory.lastDays(Self.dayCount, from: history)
        VStack(alignment: .leading, spacing: 6) {
            CardHeader(title: IslandBlock.history.title, icon: IslandBlock.history.icon, source: .history)
            chart(days)
        }
        .frame(height: Self.contentHeight(metrics), alignment: .top)
        .blockCard()
    }

    private func chart(_ days: [(date: Date, usage: DayUsage?)]) -> some View {
        VStack(spacing: 2) {
            plot(days)
                .frame(height: metrics.type(28))
                .accessibilityHidden(true)
                .overlay(dayColumns(days))
            Rectangle().fill(Color(palette.text).opacity(0.1)).frame(height: 0.5)
            HStack(spacing: 0) {
                ForEach(days, id: \.date) { entry in
                    Text(entry.date.formatted(.dateTime.weekday(.narrow)))
                        .font(.system(size: metrics.type(8))).foregroundStyle(Color(palette.textTertiary)).frame(maxWidth: .infinity)
                }
            }
        }
        .frame(height: IslandLayout.historyContent(metrics), alignment: .bottom)
    }

    /// One piece of the line: the previous week's or this week's part of a run of days.
    private struct Stroke: Identifiable {
        let id: String
        let opacity: Double
        let points: [(index: Int, peak: Double)]
    }

    /// Cuts every run at the week boundary; both sides keep the boundary day, so the line stays joined.
    private func strokes(_ runs: [[(index: Int, peak: Double)]]) -> [Stroke] {
        runs.enumerated().flatMap { run, points -> [Stroke] in
            [
                Stroke(
                    id: "\(run)-previous", opacity: Self.previousWeekOpacity, points: points.filter { $0.index <= Self.thisWeek }),
                Stroke(id: "\(run)-current", opacity: 1, points: points.filter { $0.index >= Self.thisWeek }),
            ]
            .filter { $0.points.count > 1 }
        }
    }

    /// The x axis is in columns: day `i` sits in the middle of column `i`, under its initial.
    private func plot(_ days: [(date: Date, usage: DayUsage?)]) -> some View {
        let runs = UsageHistory.segments(days)
        let line = Color(palette.textSecondary)
        return Chart {
            ForEach(strokes(runs)) { stroke in
                ForEach(stroke.points, id: \.index) { point in
                    AreaMark(
                        x: .value("Dia", Double(point.index) + 0.5), y: .value("Pico", point.peak),
                        series: .value("Troço", stroke.id), stacking: .unstacked
                    )
                    .foregroundStyle(
                        LinearGradient(colors: [line.opacity(0.22), line.opacity(0.02)], startPoint: .top, endPoint: .bottom)
                    )
                    .opacity(stroke.opacity)
                    LineMark(
                        x: .value("Dia", Double(point.index) + 0.5), y: .value("Pico", point.peak),
                        series: .value("Troço", stroke.id)
                    )
                    .lineStyle(StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(line.opacity(0.7 * stroke.opacity))
                }
            }
            ForEach(runs.flatMap { $0 }, id: \.index) { point in
                let color = color(point.peak)
                let isToday = point.index == Self.dayCount - 1
                if isToday {
                    PointMark(x: .value("Dia", Double(point.index) + 0.5), y: .value("Pico", point.peak))
                        .symbolSize(90).foregroundStyle(Color(palette.base.first ?? palette.collar))
                }
                PointMark(x: .value("Dia", Double(point.index) + 0.5), y: .value("Pico", point.peak))
                    .symbolSize(isToday ? 44 : 14)
                    .foregroundStyle(color.opacity(point.index < Self.thisWeek ? Self.previousWeekOpacity : 1))
                    .glow(color, palette, radius: isToday ? 5 : 0)
            }
        }
        .chartXScale(domain: 0.0...Double(Self.dayCount))
        .chartYScale(domain: 0.0...1.0, range: .plotDimension(padding: 4))
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
    }

    /// The calm look keeps the green for the ring only: a normal day here is grey.
    private func color(_ peak: Double) -> Color {
        palette.quietChrome && UsageLevel.level(forFraction: peak, amber: amber, red: red) == .normal
            ? Color(palette.textSecondary) : Brand.color(forFraction: peak, amber: amber, red: red, palette: palette)
    }

    /// One invisible column per day over the plot, for the hover text and VoiceOver.
    private func dayColumns(_ days: [(date: Date, usage: DayUsage?)]) -> some View {
        HStack(spacing: 0) {
            ForEach(days, id: \.date) { entry in
                let value = entry.usage.map { "\(Int(($0.sessionPeak * 100).rounded()))%" } ?? "sem dados"
                let text = "\(entry.date.formatted(.dateTime.weekday(.wide).day().month())): \(value)"
                Color.clear.contentShape(Rectangle())
                    .islandTip(text)
                    .accessibilityElement()
                    .accessibilityLabel(text)
            }
        }
    }
}
