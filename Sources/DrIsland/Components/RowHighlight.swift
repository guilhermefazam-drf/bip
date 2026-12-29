import DrIslandCore
import SwiftUI

/// The soft highlight of the row under the pointer. It reaches a little past the row, like a painted row does.
struct RowHighlight: ViewModifier {
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandContentHidden) private var contentHidden
    @State private var hovering = false

    func body(content: Content) -> some View {
        content
            .background {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color(palette.text).opacity(hovering ? 0.09 : 0))
                    .padding(.horizontal, -6).padding(.vertical, 1)
            }
            .contentShape(Rectangle())
            .onHover { hovering = $0 }
            // The cards stay alive with the island closed, where the pointer's way out may never be told.
            .onChange(of: contentHidden) { _, hidden in if hidden { hovering = false } }
            .animation(.easeOut(duration: 0.16), value: hovering)
    }
}
