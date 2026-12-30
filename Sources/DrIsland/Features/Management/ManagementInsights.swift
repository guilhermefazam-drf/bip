import DrIslandCore
import SwiftUI

/// The seven questions a lead asks about the sprint, one small card each: the answer in large type and up to three lines
/// behind it. The rest is in the tip.
struct ManagementInsights: View {
    let store: ManagementStore
    let columns: Int
    @Environment(\.islandMetrics) private var metrics
    @Environment(\.islandPalette) private var palette

    private struct Line: Identifiable {
        let id: String
        let text: String
        var value = ""
    }

    var body: some View {
        let gap = CGFloat(metrics.cardGap)
        let count = columns >= 3 ? 4 : max(columns, 1)
        let snapshot = store.shownSnapshot
        let now = Date()
        let unit = store.effectiveUnit
        let goal = snapshot.map { SprintInsights.goal($0, now: now) }
        let scope = snapshot.map { SprintInsights.scope($0, unit: unit, now: now) }
        let waits = snapshot.map { SprintInsights.waits($0, now: now) } ?? []
        let cycles = SprintInsights.cycles(
            store.side.velocitySnapshots.filter { $0.sprint.boardID == store.selectedBoard && $0.sprint.id != snapshot?.sprint.id }
                + [snapshot].compactMap { $0 }, now: now)
        let closed = Set(store.sprints.filter { $0.state == "closed" }.map(\.id))
        let repeaters = snapshot.map { SprintInsights.repeaters($0, closedSprints: closed, now: now) }
        let hygiene = snapshot.map { SprintInsights.hygiene($0, now: now) }
        let aging = store.side.bugAging

        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: gap, alignment: .top), count: count), spacing: gap) {
            card(
                "Objetivo da sprint", "star", goal.map { SprintHeadline.goal($0) },
                (goal.map { $0.blocked + $0.inProgress + $0.notStarted } ?? []).map { line($0) })
            card(
                "Âmbito que entrou", "plus.circle", scope.map { SprintHeadline.scope($0, unit: unit) },
                (scope?.items ?? []).map { line($0) })
            card(
                "Onde se espera", "hourglass", SprintHeadline.waits(waits),
                waits.map { Line(id: $0.name, text: $0.name, value: days($0.days)) })
            card(
                "Tempo de ciclo", "timer", SprintHeadline.cycles(cycles),
                cycles.suffix(3).map { Line(id: "\($0.id)", text: $0.name, value: days($0.days)) })
            card(
                "Repetentes", "arrow.uturn.backward", repeaters.map { SprintHeadline.repeaters($0) },
                (repeaters ?? []).map {
                    Line(id: $0.id, text: "\($0.item.key) \($0.item.summary)", value: "\($0.sprints) sprints")
                })
            card("Higiene", "wrench.and.screwdriver", hygiene.map { SprintHeadline.hygiene($0) }, hygieneLines(hygiene))
            card(
                "Bugs antigos", "ladybug", aging.map { SprintHeadline.bugAging(over14: $0.over14, over30: $0.over30) },
                aging.map {
                    [
                        Line(id: "14", text: "Abertos há mais de 14 dias", value: "\($0.over14)"),
                        Line(id: "30", text: "Abertos há mais de 30 dias", value: "\($0.over30)"),
                    ]
                } ?? [])
        }
    }

    private func card(_ title: String, _ icon: String, _ headline: SprintHeadline?, _ lines: [Line]) -> some View {
        ManagementCardFrame(
            title: title, icon: icon, headline: headline, height: IslandLayout.managementInsightContent(metrics)
        ) {
            if headline == nil {
                ListNote(text: ManagementStateMessage.text(for: store))
            } else {
                VStack(alignment: .leading, spacing: 3) {
                    // With more than three, the last line says how many are left.
                    ForEach(lines.prefix(lines.count > 3 ? 2 : 3)) { row($0) }
                    if lines.count > 3 {
                        Text("+\(lines.count - 2) mais").foregroundStyle(Color(palette.textTertiary))
                            .help(lines.dropFirst(2).map { "\($0.text) \($0.value)" }.joined(separator: "\n"))
                    }
                }
                .font(.system(size: CGFloat(metrics.metaSize)))
                .frame(height: IslandLayout.managementInsightList(metrics), alignment: .top)
            }
        }
    }

    private func row(_ line: Line) -> some View {
        HStack(spacing: 6) {
            Text(line.text).foregroundStyle(Color(palette.text)).lineLimit(1).help(line.text)
            Spacer(minLength: 4)
            Text(line.value).foregroundStyle(Color(palette.textSecondary)).monospacedDigit().lineLimit(1).fixedSize()
        }
        .accessibilityElement(children: .combine)
    }

    private func line(_ item: SprintDigest.Item) -> Line { Line(id: item.key, text: "\(item.key) \(item.summary)") }

    private func hygieneLines(_ hygiene: SprintInsights.Hygiene?) -> [Line] {
        guard let hygiene else { return [] }
        return hygiene.longBlocked.map { Line(id: "b\($0.key)", text: "\($0.key) \($0.summary)", value: "bloqueada") }
            + hygiene.big.map { Line(id: "g\($0.key)", text: "\($0.key) \($0.summary)", value: "grande") }
            + hygiene.unestimated.map { Line(id: "u\($0.key)", text: "\($0.key) \($0.summary)", value: "sem pontos") }
    }

    private func days(_ value: Double) -> String { SprintNumber.format(value) + " d" }
}
