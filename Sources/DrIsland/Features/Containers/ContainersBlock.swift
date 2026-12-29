import DrIslandCore
import SwiftUI

/// The «Containers» card: one row per Compose project, which opens into its services, each with its own buttons. With
/// the runtime stopped, a button that opens it.
struct ContainersBlock: View {
    let store: ContainersStore
    let state: IslandState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CardHeader(title: "Containers", icon: "shippingbox", source: .containers) {
                HStack(spacing: 6) {
                    if store.status == .ready, store.runningCount > 0 {
                        Text(store.runningCount == 1 ? "1 ativo" : "\(store.runningCount) ativos")
                    }
                    if store.status == .ready, store.runtimeApp != nil {
                        RowIconButton(symbol: "arrow.up.forward.app", help: "Abrir \(store.runtime.title)") { store.openRuntime() }
                    }
                }
            }
            if Self.showsNote(store) { ContainersNote(store: store) }
            ForEach(store.projects) { project in
                let isExpanded = state.expandedContainers.contains(project.id)
                ContainerProjectRow(
                    store: store, project: project, isExpanded: isExpanded,
                    isConfirming: Binding(
                        get: { state.confirmingContainers == project.id }, set: { state.confirmingContainers = $0 ? project.id : nil })
                ) {
                    withAnimation(RowMotion.list(reduceMotion: reduceMotion)) {
                        if isExpanded { state.expandedContainers.remove(project.id) } else { state.expandedContainers.insert(project.id) }
                    }
                }
                if isExpanded {
                    ForEach(Array(project.containers.enumerated()), id: \.element.id) { position, container in
                        ContainerRow(store: store, container: container, project: project)
                            .rowMotion(position, of: project.containers.count)
                    }
                }
            }
        }
        .animation(RowMotion.list(reduceMotion: reduceMotion), value: store.projects.flatMap { [$0.id] + $0.containers.map(\.id) })
        .frame(maxWidth: .infinity, alignment: .leading)
        .blockCard()
        // Forgotten after a few seconds, so an old «Parar 6?» is not there for a stray click later.
        .task(id: state.confirmingContainers) {
            guard state.confirmingContainers != nil, !DemoData.isOn else { return }
            try? await Task.sleep(for: .seconds(5))
            if !Task.isCancelled { state.confirmingContainers = nil }
        }
    }

    /// A row that says why there is no list, or that the one shown may be old.
    private static func showsNote(_ store: ContainersStore) -> Bool { store.status != .ready || store.projects.isEmpty }

    static func contentHeight(_ store: ContainersStore, expanded: Set<String>, metrics m: IslandMetrics) -> CGFloat {
        let rows = store.projects.reduce(0) { $0 + 1 + (expanded.contains($1.id) ? $1.containers.count : 0) }
        return CGFloat(m.cardHeader) + CGFloat(rows + (showsNote(store) ? 1 : 0)) * CGFloat(m.rowHeight)
    }
}
