import DrIslandCore
import SwiftUI

/// The state of a row, as a small disc: the one touch of colour the row has, in every theme. Without a colour it is an
/// empty ring (stopped, paused).
struct StateDot: View {
    let color: Color?
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        Circle()
            .fill(color ?? .clear)
            .overlay { if color == nil { Circle().strokeBorder(Color(palette.textTertiary), lineWidth: 1.5) } }
            .frame(width: metrics.type(7), height: metrics.type(7))
            .accessibilityHidden(true)
    }
}
