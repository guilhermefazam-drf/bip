import DrIslandCore
import SwiftUI

/// The right end of a row: its buttons, or what became of the last one pressed (running, failed, waiting for a yes).
struct ContainerControls: View {
    let store: ContainersStore
    let target: ContainerTarget
    let name: String
    let actions: [ContainerAction]
    /// How many containers «Parar» stops; more than one asks first.
    let stopsMany: Int
    @Binding var isConfirming: Bool
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        if let action = store.pending[target] {
            HStack(spacing: 5) {
                ProgressView().controlSize(.mini)
                Text(action.progress).font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(Color(palette.textSecondary))
            }
            .fixedSize()
            .accessibilityElement(children: .combine)
        } else if let error = store.errors[target] {
            HStack(spacing: 2) {
                Text(error)
                    .font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(Color(palette.red))
                    .lineLimit(1).truncationMode(.tail)
                    .islandTip(error, reads: .nothing)
                ContainerButton(symbol: "xmark", help: "Fechar o erro") { store.dismissError(target) }
            }
        } else if isConfirming {
            HStack(spacing: 2) {
                Button {
                    isConfirming = false
                    store.perform(.stop, on: target)
                } label: {
                    Text("Parar \(stopsMany)?")
                        .font(.system(size: CGFloat(metrics.metaSize), weight: .semibold))
                        .foregroundStyle(Color(palette.red))
                        .padding(.horizontal, 8)
                        .frame(height: metrics.room(18))
                        .background(Capsule().fill(Color(palette.red).opacity(0.18)))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .pointingHandCursor()
                .accessibilityLabel("Confirmar: parar \(stopsMany) containers de \(name)")
                ContainerButton(symbol: "xmark", help: "Cancelar") { isConfirming = false }
            }
            .fixedSize()
        } else {
            HStack(spacing: 0) {
                ForEach(actions, id: \.self) { action in
                    ContainerButton(symbol: symbol(action), help: "\(action.title) \(name)") {
                        if action == .stop, stopsMany > 1 { isConfirming = true } else { store.perform(action, on: target) }
                    }
                }
            }
            .fixedSize()
        }
    }

    private func symbol(_ action: ContainerAction) -> String {
        switch action {
        case .start: "play.fill"
        case .stop: "stop.fill"
        case .restart: "arrow.clockwise"
        }
    }
}
