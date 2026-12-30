import DrIslandCore
import SwiftUI

/// Whether bugs are piling up: created against resolved, week by week.
struct BugsCard: View {
    @Environment(\.islandMetrics) private var metrics
    let side: ManagementSideData

    var body: some View {
        ManagementCardFrame(
            title: "Bugs · \(BugFlow.defaultWeeks) semanas", icon: "ladybug", headline: side.bugs.map { SprintHeadline.bugs($0) }
        ) {
            if let bugs = side.bugs {
                BugsChart(weeks: bugs.weeks).frame(height: IslandLayout.managementChart(metrics))
            } else {
                ListNote(text: message)
            }
        }
    }

    private var message: String {
        switch side.bugsPhase {
        case .error(let text): return text
        case .ok: return "Sem bugs nas últimas semanas"
        case .idle, .loading: return "A carregar…"
        }
    }
}
