import DrIslandCore
import SwiftUI

/// How a list row comes and goes while the island is open: it slides down into place, one row after the other, and only
/// fades on the way out. With Reduce Motion nothing slides.
struct RowMotion: ViewModifier {
    let index: Int
    /// How many rows the list has, for the pause between them.
    let count: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let spring = Animation.spring(response: 0.38, dampingFraction: 0.86)

    /// For the change that adds or removes rows; nil with Reduce Motion, so nothing moves to make room.
    static func list(reduceMotion: Bool) -> Animation? { reduceMotion ? nil : spring }

    func body(content: Content) -> some View {
        let insertion: AnyTransition =
            reduceMotion
            ? .opacity.animation(.easeOut(duration: 0.2))
            : .opacity.combined(with: .offset(y: -8))
                .animation(Self.spring.delay(EntranceOrder.delay(index: index, count: count)))
        return content.transition(
            .asymmetric(insertion: insertion, removal: .opacity.animation(.easeOut(duration: 0.14))))
    }
}

extension View {
    func rowMotion(_ index: Int, of count: Int) -> some View { modifier(RowMotion(index: index, count: count)) }
}
