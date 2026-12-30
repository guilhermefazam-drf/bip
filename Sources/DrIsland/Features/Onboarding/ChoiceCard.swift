import SwiftUI

/// One of a set of options, as a big card with an icon.
struct ChoiceCard: View {
    let symbol: String
    let title: String
    let detail: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            OnboardingCard(selected: selected) {
                VStack(spacing: 10) {
                    Image(systemName: symbol)
                        .font(.system(size: 28, weight: .light))
                        .foregroundStyle(selected ? OnboardingTheme.accent : .secondary)
                        .frame(height: 34)
                        .accessibilityHidden(true)
                    Text(title).font(.headline).multilineTextAlignment(.center)
                    Text(detail).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    Spacer(minLength: 0)
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selected ? OnboardingTheme.accent : .secondary)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, minHeight: 170)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
