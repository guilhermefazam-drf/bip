import DrIslandCore
import SwiftUI

/// The shortcuts, in both themes: small, grey icons at the footer's left end, in colour
/// under the pointer. What is playing has its own place, in the middle of the footer (`FooterPlayer`).
struct FooterShortcuts: View {
    let shortcuts: [DevShortcut]
    /// The footer row's height.
    let height: CGFloat
    @State private var hovered: String?
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    /// Share of an app icon's canvas taken by its artwork (Apple's icon grid: 824 of 1024 pt).
    private static let artwork: CGFloat = 824.0 / 1024.0

    var body: some View {
        let icon = CGFloat(metrics.footerIcon), target = CGFloat(metrics.footerIconTarget)
        return HStack(spacing: 8) {
            ForEach(shortcuts, id: \.id) { shortcut in
                let isHovered = hovered == shortcut.id
                Button {
                    ShortcutLauncher.open(shortcut)
                } label: {
                    Image(nsImage: AppIcons.icon(forFile: shortcut.appPath))
                        .resizable().interpolation(.high)
                        .frame(width: icon / Self.artwork, height: icon / Self.artwork)
                        .frame(width: icon, height: icon)
                        .saturation(isHovered ? 1 : 0)
                        .opacity(isHovered ? 1 : 0.6)
                        .animation(.easeOut(duration: 0.15), value: isHovered)
                        .frame(width: target, height: target)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.islandPress)
                .padding(.horizontal, (icon - target) / 2)  // the icons keep their places
                .pointingHandCursor()
                .onHover { inside in
                    if inside { hovered = shortcut.id } else if hovered == shortcut.id { hovered = nil }
                }
                .islandTip(shortcut.folder.map { "\(shortcut.name) · \(($0 as NSString).lastPathComponent)" } ?? shortcut.name)
            }
        }
        .frame(height: height)
    }
}
