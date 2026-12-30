import DrIslandCore
import SwiftUI

/// The burndown of the selected sprint: how it will end, and the chart with its forecast.
struct BurndownCard: View {
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    let store: ManagementStore

    var body: some View {
        // `burndown` recomputes on every read (it uses `Date()`): read it once per render.
        let snapshot = store.snapshot
        let burndown = store.burndown
        let boardMismatch = snapshot.map { $0.sprint.boardID != store.selectedBoard } ?? false
        let ready =
            snapshot != nil && burndown != nil && !boardMismatch
            && !(burndown?.points.isEmpty ?? true) && !(burndown?.points.allSatisfy { $0.scope == 0 } ?? true)
        let sprint = snapshot?.sprint
        let pace =
            ready
            ? burndown.flatMap {
                SprintPace.compute(
                    $0, start: sprint?.start, end: sprint?.end, closed: sprint?.state == "closed", now: Date(), calendar: .current)
            } : nil
        let headline = SprintHeadline.burndown(pace, unit: store.effectiveUnit, closed: sprint?.state == "closed")
        ManagementCardFrame(title: "Burndown", icon: "chart.xyaxis.line", headline: headline) {
            if ready, let burndown, store.effectiveUnit == .points, burndown.showsMissingPointsWarning {
                Button {
                    store.unit = .tasks
                } label: {
                    Pill(BurndownSummary.missingPointsText(burndown), Color(palette.amber))
                }
                .buttonStyle(.islandPress)
                .accessibilityLabel(BurndownSummary.missingPointsText(burndown))
                .accessibilityHint("Muda para a contagem em tasks")
            }
            if case .error(let message) = store.status { Pill(message, Color(palette.red)) }
        } content: {
            if ready, let burndown, let snapshot {
                BurndownChart(result: burndown, end: snapshot.sprint.end, forecast: pace?.forecastLeft)
                    .frame(height: IslandLayout.managementChart(metrics))
            } else {
                ListNote(text: emptyText(burndown: burndown, boardMismatch: boardMismatch))
            }
        }
    }

    private func emptyText(burndown: BurndownResult?, boardMismatch: Bool) -> String {
        guard let burndown, !boardMismatch else { return ManagementStateMessage.text(for: store) }
        return burndown.memberCount == 0 ? "Sem tasks nesta sprint" : "Sem pontos nesta sprint"
    }
}
