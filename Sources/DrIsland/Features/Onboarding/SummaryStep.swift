import DrIslandCore
import SwiftUI

/// What was chosen and what is still missing.
struct SummaryStep: View {
    let store: OnboardingStore
    @AppStorage(SettingsKey.historySyncMode) private var modeRaw = HistorySyncMode.gist.rawValue
    @AppStorage(SettingsKey.profiles) private var profiles = ""
    @AppStorage(SettingsKey.jiraEnabled) private var jiraEnabled = false

    var body: some View {
        VStack(spacing: 12) {
            ForEach(store.requirements, id: \.service) { requirement in
                let off = requirement.service == .jira && !jiraEnabled
                item(
                    requirement.service.title, off ? "Desligado" : requirement.message,
                    symbol: off
                        ? "minus.circle.fill" : requirement.state == .ready ? "checkmark.circle.fill" : "exclamationmark.circle.fill",
                    color: off ? .secondary : requirement.state == .ready ? .green : .orange)
            }
            item(
                "Guardar em", (HistorySyncMode(rawValue: modeRaw) ?? .gist).title, symbol: "externaldrive.fill",
                color: OnboardingTheme.accent)
            item(
                "Perfis", ProfileList.decode(profiles)?.profiles.map(\.name).joined(separator: ", ") ?? "Um só",
                symbol: "person.2.fill", color: OnboardingTheme.accent)
            if store.jiraTokenMissing {
                Label("Falta o token do Jira: cola-o em Definições → Jira.", systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
            }
            Text("Abre a ilha no topo do ecrã. Tudo isto se muda nas Definições.").font(.callout).foregroundStyle(.secondary)
        }
    }

    private func item(_ title: String, _ value: String, symbol: String, color: Color) -> some View {
        OnboardingCard {
            HStack(spacing: 12) {
                Image(systemName: symbol).foregroundStyle(color).font(.title3).accessibilityHidden(true)
                Text(title).font(.headline)
                Spacer()
                Text(value).foregroundStyle(.secondary).multilineTextAlignment(.trailing)
            }
        }
    }
}
