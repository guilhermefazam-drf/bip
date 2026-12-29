import DrIslandCore
import SwiftUI

/// The second click of an action that cannot be taken back, in the row itself: «Parar 6?» and a way out.
struct ConfirmPill: View {
    let question: String
    /// What the question leaves to the row around it, for VoiceOver.
    let spoken: String
    let confirm: () -> Void
    let cancel: () -> Void
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        HStack(spacing: 2) {
            Button(action: confirm) {
                Text(question)
                    .font(.system(size: CGFloat(metrics.metaSize), weight: .semibold))
                    .foregroundStyle(Color(palette.red))
                    .padding(.horizontal, 8)
                    .frame(height: metrics.room(18))
                    .background(Capsule().fill(Color(palette.red).opacity(0.18)))
                    .contentShape(Capsule())
            }
            .buttonStyle(.islandPress)
            .pointingHandCursor()
            .accessibilityLabel("Confirmar: \(spoken)")
            RowIconButton(symbol: "xmark", help: "Cancelar", action: cancel)
        }
        .fixedSize()
    }
}
