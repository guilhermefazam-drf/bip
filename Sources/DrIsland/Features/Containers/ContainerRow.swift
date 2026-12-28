import DrIslandCore
import SwiftUI

/// One container under its project: its state, its ports (a click opens them in the browser) and its buttons.
struct ContainerRow: View {
    let store: ContainersStore
    let container: Container
    let project: ContainerProject
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    /// The width of the project's chevron.
    static func indent(_ metrics: IslandMetrics) -> CGFloat { metrics.type(10) }
    /// More than these go in the tip of the last one.
    private static let shownPorts = 2

    var body: some View {
        HStack(spacing: 8) {
            ContainerDot(tone: container.tone)
                .padding(.leading, Self.indent(metrics) + 8)
            Text(container.title)
                .font(.system(size: CGFloat(metrics.bodySize)))
                .foregroundStyle(Color(palette.textSecondary))
                .lineLimit(1).truncationMode(.tail)
                .islandTip(tip, reads: .hint)
            if container.isFinishedJob {
                Text("concluído").font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(Color(palette.textTertiary)).fixedSize()
            }
            if container.isActive {
                ForEach(container.ports.prefix(Self.shownPorts), id: \.self) { ContainerPortLink(port: $0) }
                if container.ports.count > Self.shownPorts {
                    Text("+\(container.ports.count - Self.shownPorts)")
                        .font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(Color(palette.textTertiary)).fixedSize()
                        .islandTip(container.ports.dropFirst(Self.shownPorts).map { ":\($0)" }.joined(separator: " "))
                }
            }
            Spacer(minLength: 0)
            // While the whole project is changing, its row shows the progress for all of them.
            if project.target.flatMap({ store.pending[$0] }) == nil {
                ContainerControls(
                    store: store, target: .container(id: container.id), name: container.title, actions: container.actions,
                    stopsMany: 1, isConfirming: .constant(false))
            }
        }
        .modifier(ListRowFrame(tint: nil, mark: nil))
    }

    private var tip: String {
        [container.name, container.health == .unhealthy ? "a verificação de saúde falha" : container.tone.spoken].joined(separator: " · ")
    }
}
