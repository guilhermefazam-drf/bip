import SwiftUI

/// The island's buttons: they sink a little while pressed. Dims when disabled, like the plain style it stands in for.
struct IslandPressStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        return configuration.label
            .opacity(!isEnabled ? 0.45 : pressed ? 0.7 : 1)
            .scaleEffect(pressed && !reduceMotion ? 0.95 : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.65), value: pressed)
    }
}

extension ButtonStyle where Self == IslandPressStyle {
    static var islandPress: IslandPressStyle { IslandPressStyle() }
}
