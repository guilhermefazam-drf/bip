import DrIslandCore
import SwiftUI

/// The state of a container or project. The one touch of colour of its row, in every theme.
struct ContainerDot: View {
    let tone: ContainerTone
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        Circle()
            .fill(tone == .stopped ? .clear : color)
            .overlay { if tone == .stopped { Circle().strokeBorder(color, lineWidth: 1.5) } }
            .frame(width: metrics.type(7), height: metrics.type(7))
            .accessibilityHidden(true)
    }

    private var color: Color {
        switch tone {
        case .stopped: Color(palette.textTertiary)
        case .running: Color(palette.green)
        case .attention: Color(palette.amber)
        case .failing: Color(palette.red)
        }
    }
}
