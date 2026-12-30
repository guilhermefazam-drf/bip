import DrIslandCore
import SwiftUI

/// Where the person is and the way on: the same under every step, the cards one included.
struct OnboardingFooter: View {
    let store: OnboardingStore

    static let height: CGFloat = 34

    var body: some View {
        HStack(spacing: 10) {
            if let previous = store.step.previous {
                Button("Anterior") { store.step = previous }
            }
            Spacer()
            HStack(spacing: 6) {
                ForEach(OnboardingStep.allCases, id: \.rawValue) { step in
                    Capsule().fill(step == store.step ? OnboardingTheme.accent : Color.primary.opacity(0.2))
                        .frame(width: step == store.step ? 18 : 6, height: 6)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Passo \(store.step.rawValue + 1) de \(OnboardingStep.allCases.count)")
            Spacer()
            if let next = store.step.next {
                Button("Saltar") { store.step = next }.buttonStyle(.link)
                Button(store.step == .welcome ? "Começar" : "Continuar") { store.step = next }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            } else {
                Button("Concluir") { store.finish() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .tint(OnboardingTheme.accent)
        .frame(height: Self.height)
    }
}
