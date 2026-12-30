import DrIslandCore
import SwiftUI

/// The calm look's alerts: a bell in the header with the unread count; a click opens `AlertsPopover` under it.
/// With alerts not read yet it takes the accent colour; each time `ring` changes it swings from its top, as a
/// struck bell does, and the count swells.
struct AlertsBell: View {
    private struct Swing {
        var angle = 0.0
        var scale = 1.0
    }

    let unreadCount: Int
    let isOpen: Bool
    let height: CGFloat
    let ink: Color
    let accent: Color
    let ring: Int
    let toggle: () -> Void

    private var hasNew: Bool { unreadCount > 0 }

    var body: some View {
        Button(action: toggle) {
            KeyframeAnimator(initialValue: Swing(), trigger: ring) { swing in
                HStack(spacing: 3) {
                    Image(systemName: isOpen || hasNew ? "bell.fill" : "bell").font(.system(size: 12))
                        .rotationEffect(.degrees(swing.angle), anchor: .top)
                    if hasNew {
                        Text("\(unreadCount)").font(.system(size: 11)).monospacedDigit().scaleEffect(swing.scale)
                    }
                }
            } keyframes: { _ in
                KeyframeTrack(\.angle) {
                    CubicKeyframe(18, duration: 0.1)
                    CubicKeyframe(-16, duration: 0.14)
                    CubicKeyframe(12, duration: 0.14)
                    CubicKeyframe(-8, duration: 0.14)
                    CubicKeyframe(4, duration: 0.14)
                    CubicKeyframe(0, duration: 0.14)
                }
                KeyframeTrack(\.scale) {
                    CubicKeyframe(1.35, duration: 0.2)
                    CubicKeyframe(1, duration: 0.3)
                }
            }
            .foregroundStyle(hasNew ? accent : ink.opacity(isOpen ? 0.9 : 0.65))
            .padding(.horizontal, 6)
            .frame(height: height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.islandPress)
        .pointingHandCursor()
        .islandTip(hasNew ? "Avisos · \(unreadCount) por ler" : "Avisos")
    }
}
