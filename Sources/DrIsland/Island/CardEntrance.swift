import SwiftUI

/// How one card comes in as the island opens: a fade with a slight growth from the top, `delay` after the first card.
/// Going back is instant: by then the whole content is invisible. A card made while the island is open is simply there.
struct CardEntrance: ViewModifier {
    let shown: Bool
    /// Seconds after the first card, at speed 1.
    let delay: TimeInterval
    let speed: Double
    let reduceMotion: Bool

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .scaleEffect(shown || reduceMotion ? 1 : 0.96, anchor: .top)
            .animation(shown ? arrival : nil, value: shown)
    }

    private var arrival: Animation {
        reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.36 / speed, dampingFraction: 0.9).delay(delay / speed)
    }
}
