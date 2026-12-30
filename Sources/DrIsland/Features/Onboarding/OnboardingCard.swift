import SwiftUI

/// A soft rounded panel; `selected` draws the accent border around a chosen one.
struct OnboardingCard<Content: View>: View {
    var selected = false
    @ViewBuilder var content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: OnboardingTheme.radius, style: .continuous)
        content
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(selected ? OnboardingTheme.accent.opacity(0.14) : OnboardingTheme.cardFill, in: shape)
            .overlay(shape.stroke(selected ? OnboardingTheme.accent : OnboardingTheme.cardStroke, lineWidth: selected ? 2 : 1))
    }
}
