import DrIslandCore
import SwiftUI

/// A row's small icon button: quiet until the pointer is over it, so a list of them does not compete with the names.
struct ContainerButton: View {
    let symbol: String
    let help: String
    let action: () -> Void
    @Environment(\.islandMetrics) private var metrics
    @State private var hovering = false

    static func size(_ metrics: IslandMetrics) -> CGFloat { min(metrics.room(22), CGFloat(metrics.rowHeight)) }

    var body: some View {
        CircleButton(symbol: symbol, size: Self.size(metrics), help: help, action: action)
            .opacity(hovering ? 1 : 0.6)
            .onHover { hovering = $0 }
    }
}
