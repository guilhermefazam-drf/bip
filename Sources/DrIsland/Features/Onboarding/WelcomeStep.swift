import DrIslandCore
import SwiftUI

struct WelcomeStep: View {
    var body: some View {
        VStack(spacing: 12) {
            feature("gauge.with.dots.needle.67percent", "Claude", .claude)
            feature("arrow.triangle.pull", "Pull requests", .github)
            feature("checklist", "Jira", .jira)
            Text("Podes saltar qualquer passo e voltar mais tarde em Definições → Geral.")
                .font(.callout).foregroundStyle(.secondary).padding(.top, 8)
        }
    }

    private func feature(_ symbol: String, _ title: String, _ service: Requirement.Service) -> some View {
        OnboardingCard {
            HStack(spacing: 14) {
                Image(systemName: symbol)
                    .font(.title2)
                    .foregroundStyle(OnboardingTheme.accent)
                    .frame(width: 46, height: 46)
                    .background(OnboardingTheme.accent.opacity(0.14), in: .rect(cornerRadius: 11))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    Text(.init(service.source)).font(.callout).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
