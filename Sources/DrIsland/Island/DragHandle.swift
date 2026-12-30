import SwiftUI

/// The grip in the open island's header: pressed and moved, it takes the island to another edge without ⌘ (which only
/// the closed one needs, since hovering opens it). The panel tracks the press (`IslandPanel.gripZone`); this only says
/// when the pointer is on it.
struct DragHandle: View {
    let state: IslandState
    let height: CGFloat
    let ink: Color

    var body: some View {
        Image(systemName: "arrow.up.and.down.and.arrow.left.and.right")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(ink.opacity(0.55))
            .frame(width: 24, height: height)
            .contentShape(Rectangle())
            .onHover { state.overDragHandle = $0 }
            .onDisappear { state.overDragHandle = false }
            .accessibilityLabel("Arrastar para mudar de sítio")
            .islandTip("Arrastar para mudar de sítio")
    }
}
