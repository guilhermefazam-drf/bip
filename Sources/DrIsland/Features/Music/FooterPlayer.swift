import DrIslandCore
import SwiftUI

/// What is playing, in the middle of the open island's footer (Bento): cover, title, and previous, play/pause and next.
struct FooterPlayer: View {
    let store: MusicStore
    /// 0 leaves the title out (it stays in the tip).
    let titleWidth: CGFloat
    let height: CGFloat
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        if let playing = store.nowPlaying {
            let name = playing.artist.isEmpty ? playing.title : "\(playing.title) · \(playing.artist)"
            HStack(spacing: 8) {
                if let artwork = store.artwork {
                    Image(nsImage: artwork).resizable().aspectRatio(contentMode: .fill)
                        .frame(width: height, height: height)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .accessibilityHidden(true)
                }
                if titleWidth > 0 {
                    Text(name).font(.system(size: metrics.footerTitle)).lineLimit(1)
                        .foregroundStyle(Color(palette.textSecondary))
                        .frame(maxWidth: metrics.type(titleWidth))
                        .fixedSize(horizontal: true, vertical: false)
                }
                control("backward.fill", "Anterior") { store.previous() }
                control(playing.isPlaying ? "pause.fill" : "play.fill", playing.isPlaying ? "Pausar" : "Tocar") { store.playPause() }
                control("forward.fill", "Seguinte") { store.next() }
            }
            .frame(height: height)
            .islandTip(name)
        }
    }

    private func control(_ symbol: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: metrics.footerControl, weight: .bold))
                .foregroundStyle(Color(palette.text))
                .frame(width: metrics.room(22), height: height)
                .contentShape(Rectangle())
        }
        .buttonStyle(.islandPress)
        .pointingHandCursor()
        .accessibilityLabel(label)
    }
}
