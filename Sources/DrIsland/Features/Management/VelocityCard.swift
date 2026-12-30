import DrIslandCore
import SwiftUI

/// How much fits in a sprint: planned against finished over the last closed sprints of the board.
struct VelocityCard: View {
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    let store: ManagementStore

    var body: some View {
        let result = store.side.velocity(unit: store.effectiveUnit)
        let headline = SprintHeadline.velocity(result, unit: store.effectiveUnit)
        ManagementCardFrame(title: "Velocity", icon: "speedometer", headline: headline) {
            if !result.sprints.isEmpty, store.side.velocityPhase == .loading { Pill("a ler mais…", Color(palette.neutral)) }
        } content: {
            if result.sprints.isEmpty {
                ListNote(text: message)
            } else {
                VelocityChart(result: result).frame(height: IslandLayout.managementChart(metrics))
            }
        }
    }

    private var message: String {
        switch store.side.velocityPhase {
        case .error(let text): return text
        case .ok: return "Sem sprints fechadas neste board"
        case .idle, .loading: return "A carregar…"
        }
    }
}
