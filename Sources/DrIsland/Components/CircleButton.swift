import AppKit
import DrIslandCore
import SwiftUI

/// A round icon button; `filled` is the main action of a group (white disc, dark glyph).
struct CircleButton: View {
    let symbol: String
    var size: CGFloat = 26
    var filled = false
    let help: String
    let action: () -> Void
    @Environment(\.islandPalette) private var palette
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovering = false
    @Environment(\.islandContentHidden) private var contentHidden

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(filled ? Color(palette.base.last!) : Color(palette.text).opacity(0.9))
                .frame(width: size, height: size)
                .background(Circle().fill(filled ? Color(palette.text) : Color(palette.text).opacity(hovering ? 0.12 : 0)))
                .contentShape(Circle())
        }
        .buttonStyle(.islandPress)
        .pointingHandCursor()
        .scaleEffect(hovering && !reduceMotion ? 1.08 : 1)
        .onHover { hovering = $0 }
        .onChange(of: contentHidden) { _, hidden in if hidden { hovering = false } }
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: hovering)
        .islandTip(help)
    }
}
