import DrIslandCore
import SwiftUI

/// The mini island, staying down while the setup assistant is minimized: the same shape as for an alert, with one row
/// that goes back to the assistant.
struct AssistantReminder: View {
    let metrics: NotchMetrics
    let collapsedRadius: CGFloat
    /// A screen without a notch: the pill is rounded all over and has no shoulders.
    let isRound: Bool
    let resume: () -> Void

    /// The part under the notch, which is also what takes the click.
    static let size = CGSize(width: IslandLayout.peekWidth, height: IslandLayout.peekRowHeight + 16)

    var body: some View {
        let shape = IslandShape(
            widthProgress: 1, heightProgress: 1, notchWidth: metrics.width, notchHeight: metrics.height,
            collapsedRadius: collapsedRadius, expandedRadius: 18, closedTop: isRound)
        Button(action: resume) {
            HStack(spacing: 8) {
                Image(systemName: "gearshape.fill").foregroundStyle(OnboardingTheme.accent).accessibilityHidden(true)
                Text("Continuar a configuração").font(.system(size: 12, weight: .semibold)).lineLimit(1)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold)).opacity(0.6)
                    .accessibilityHidden(true)
            }
            .foregroundStyle(.white)
            .frame(height: IslandLayout.peekRowHeight)
            .padding(.horizontal, 18)
            .islandUpright()
            .padding(.top, metrics.height + 6)
            .frame(width: Self.size.width, height: metrics.height + Self.size.height, alignment: .top)
            .background { shape.fill(Color.black) }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .background(alignment: .top) {
            if !isRound {
                IslandShoulders(widthProgress: 1, heightProgress: 1, notchWidth: metrics.width, expandedRadius: 10)
                    .fill(Color.black)
            }
        }
    }
}
