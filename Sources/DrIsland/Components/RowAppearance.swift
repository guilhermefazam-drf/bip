import DrIslandCore
import SwiftUI

/// Rows that are born together with their list (the bell, the day briefing) come in one after the other once `shown`
/// turns true, where a transition would not run. Going back is instant.
struct RowAppearance: ViewModifier {
    let shown: Bool
    let index: Int
    let count: Int
    /// The user's opening speed.
    let speed: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : -8)
            .animation(shown ? arrival : nil, value: shown)
    }

    private var arrival: Animation {
        reduceMotion
            ? .easeOut(duration: 0.2)
            : RowMotion.spring.delay(EntranceOrder.delay(index: index, count: count) / speed)
    }
}

extension View {
    func rowAppearance(_ shown: Bool, _ index: Int, of count: Int, speed: Double = 1) -> some View {
        modifier(RowAppearance(shown: shown, index: index, count: count, speed: speed))
    }
}
