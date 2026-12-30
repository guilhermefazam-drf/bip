import DrIslandCore
import SwiftUI

/// Asked by «Cancelar» when there are changes to lose. Drawn inside the island: a system alert would take the focus
/// from the app in use.
struct DiscardConfirmation: View {
    let keep: () -> Void
    let discard: () -> Void

    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        VStack(spacing: 10) {
            Text("Perder as alterações?").font(.system(size: CGFloat(metrics.titleSize), weight: .semibold))
            Text("Tudo volta a estar como quando entraste em «Editar».")
                .font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(Color(palette.textSecondary))
                .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                button("Continuar a editar", color: palette.accent, action: keep)
                button("Perder alterações", color: palette.toneColor(.critical), action: discard)
            }
        }
        .padding(14)
        .frame(maxWidth: 300)
        // Opaque under the card's surface, which is translucent: the controls behind must not show through.
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(palette.surface))
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(palette.isLight ? Color.white : Color.black))
        )
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color(palette.border), lineWidth: 1))
        .shadow(color: .black.opacity(0.5), radius: 14, y: 4)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
    }

    private func button(_ title: String, color: ThemeColor, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: CGFloat(metrics.metaSize), weight: .semibold)).foregroundStyle(Color(color))
                .lineLimit(1).minimumScaleFactor(0.7)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity, minHeight: CGFloat(AppearancePanel.minimumRow))
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color(color).opacity(0.16)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.islandPress)
    }
}
