import DrIslandCore
import SwiftUI

/// One insight: the answer in large type, what is behind it in the tip.
struct ManagementInsightCard: View {
    let store: ManagementStore
    let insight: ManagementInsight
    @Environment(\.islandMetrics) private var metrics

    private struct Content {
        let title: String
        let icon: String
        var headline: SprintHeadline?
        var lines: [String] = []
    }

    var body: some View {
        let content = self.content
        ManagementCardFrame(
            title: content.title, icon: content.icon, headline: content.headline,
            height: IslandLayout.managementInsightContent(metrics)
        ) {
            if content.headline == nil { ListNote(text: ManagementStateMessage.text(for: store)) }
        }
        .help(content.lines.joined(separator: "\n"))
    }

    private var content: Content {
        let snapshot = store.shownSnapshot
        let now = Date()
        let unit = store.effectiveUnit
        switch insight {
        case .goal:
            let goal = snapshot.map { SprintInsights.goal($0, now: now) }
            return Content(
                title: "Objetivo da sprint", icon: "star", headline: goal.map { SprintHeadline.goal($0) },
                lines: (goal.map { $0.blocked + $0.inProgress + $0.notStarted } ?? []).map { line($0) })
        case .scope:
            let scope = snapshot.map { SprintInsights.scope($0, unit: unit, now: now) }
            return Content(
                title: "Âmbito que entrou", icon: "plus.circle", headline: scope.map { SprintHeadline.scope($0, unit: unit) },
                lines: (scope?.items ?? []).map { line($0) })
        case .waits:
            let waits = snapshot.map { SprintInsights.waits($0, now: now) } ?? []
            return Content(
                title: "Onde se espera", icon: "hourglass", headline: SprintHeadline.waits(waits),
                lines: waits.map { "\($0.name) · \(days($0.days))" })
        case .cycle:
            let earlier = store.side.velocitySnapshots.filter {
                $0.sprint.boardID == store.selectedBoard && $0.sprint.id != snapshot?.sprint.id
            }
            let cycles = SprintInsights.cycles(earlier + [snapshot].compactMap { $0 }, now: now)
            return Content(
                title: "Tempo de ciclo", icon: "timer", headline: SprintHeadline.cycles(cycles),
                lines: cycles.suffix(3).map { "\($0.name) · \(days($0.days))" })
        case .repeaters:
            let closed = Set(store.sprints.filter { $0.state == "closed" }.map(\.id))
            let repeaters = snapshot.map { SprintInsights.repeaters($0, closedSprints: closed, now: now) }
            return Content(
                title: "Repetentes", icon: "arrow.uturn.backward", headline: repeaters.map { SprintHeadline.repeaters($0) },
                lines: (repeaters ?? []).map { "\(line($0.item)) · \($0.sprints) sprints" })
        case .hygiene:
            let hygiene = snapshot.map { SprintInsights.hygiene($0, now: now) }
            return Content(
                title: "Higiene", icon: "wrench.and.screwdriver", headline: hygiene.map { SprintHeadline.hygiene($0) },
                lines: hygiene.map { hygiene in
                    hygiene.longBlocked.map { "\(line($0)) · bloqueada" } + hygiene.big.map { "\(line($0)) · grande" }
                        + hygiene.unestimated.map { "\(line($0)) · sem pontos" }
                } ?? [])
        case .bugAging:
            let aging = store.side.bugAging
            return Content(
                title: "Bugs antigos", icon: "ladybug",
                headline: aging.map { SprintHeadline.bugAging(over14: $0.over14, over30: $0.over30) },
                lines: aging.map {
                    ["Abertos há mais de 14 dias · \($0.over14)", "Abertos há mais de 30 dias · \($0.over30)"]
                } ?? [])
        }
    }

    private func line(_ item: SprintDigest.Item) -> String { "\(item.key) \(item.summary)" }
    private func days(_ value: Double) -> String { SprintNumber.format(value) + " d" }
}
