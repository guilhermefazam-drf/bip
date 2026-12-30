import DrIslandCore
import SwiftUI

/// Whether anything is stuck, where the sprint's work is (a bar by status group) and the tasks waiting the longest.
struct FlowCard: View {
    let store: ManagementStore

    var body: some View {
        let snapshot = store.snapshot
        let boardMismatch = snapshot.map { $0.sprint.boardID != store.selectedBoard } ?? false
        let result = snapshot.flatMap { boardMismatch ? nil : FlowMetrics.compute($0, unit: store.effectiveUnit, now: Date()) }
        let headline = result.flatMap { SprintHeadline.flow($0, unit: store.effectiveUnit) }
        ManagementCardFrame(title: "Fluxo", icon: "arrow.triangle.branch", headline: headline) {
        } content: {
            if let result {
                FlowBody(result: result)
            } else {
                ListNote(text: ManagementStateMessage.text(for: store))
            }
        }
    }
}
