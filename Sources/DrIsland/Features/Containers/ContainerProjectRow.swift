import DrIslandCore
import SwiftUI

/// A Compose project: its state, how many of its services run, and the buttons for all of them. A click opens it.
struct ContainerProjectRow: View {
    let store: ContainersStore
    let project: ContainerProject
    let isExpanded: Bool
    @Binding var isConfirming: Bool
    let toggle: () -> Void
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        HStack(spacing: 8) {
            Button(action: toggle) {
                HStack(spacing: 8) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: metrics.type(9), weight: .semibold))
                        .foregroundStyle(Color(palette.textTertiary))
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .frame(width: ContainerRow.indent(metrics))
                    ContainerDot(tone: project.tone)
                    Text(project.name)
                        .font(.system(size: CGFloat(metrics.bodySize), weight: .medium))
                        .foregroundStyle(Color(project.isActive ? palette.text : palette.textSecondary))
                        .lineLimit(1).truncationMode(.tail)
                    Text("\(project.running)/\(project.total)")
                        .font(.system(size: CGFloat(metrics.metaSize)).monospacedDigit())
                        .foregroundStyle(Color(palette.textSecondary))
                        .fixedSize()
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.islandPress)
            .pointingHandCursor()
            .accessibilityLabel("\(project.name), \(project.running) de \(project.total) ativos, \(project.tone.spoken)")
            .accessibilityHint(isExpanded ? "Fechar" : "Ver os containers")
            if let target = project.target {
                ContainerControls(
                    store: store, target: target, name: project.name, actions: project.actions,
                    stopsMany: project.running, isConfirming: $isConfirming)
            }
        }
        .modifier(ListRowFrame(tint: project.tone == .failing ? Color(palette.red).opacity(0.12) : nil, mark: nil))
    }
}
