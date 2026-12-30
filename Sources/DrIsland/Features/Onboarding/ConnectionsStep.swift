import DrIslandCore
import SwiftUI

/// What the cards need and whether this Mac has it.
struct ConnectionsStep: View {
    let store: OnboardingStore
    @AppStorage(SettingsKey.jiraEnabled) private var jiraEnabled = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            card(.github, "arrow.triangle.pull") { EmptyView() }
            card(.claude, "gauge.with.dots.needle.67percent") {
                if store.requirement(.claude).state != .ready {
                    Text("Se o macOS pedir acesso ao Keychain, escolhe «Permitir sempre».").font(.caption).foregroundStyle(.secondary)
                }
            }
            card(.jira, "checklist") {
                Toggle("Mostrar o Jira na ilha", isOn: $jiraEnabled).toggleStyle(.switch)
                if jiraEnabled { JiraConnectionFields { Task { await store.check() } } }
            }
            Button {
                Task { await store.check() }
            } label: {
                Label("Verificar de novo", systemImage: "arrow.clockwise")
            }
            .disabled(store.requirements.contains { $0.state == .checking })
        }
    }

    private func card(_ service: Requirement.Service, _ symbol: String, @ViewBuilder extra: () -> some View) -> some View {
        RequirementCard(requirement: store.requirement(service), symbol: symbol, help: { store.help = service }, extra: extra)
    }
}
