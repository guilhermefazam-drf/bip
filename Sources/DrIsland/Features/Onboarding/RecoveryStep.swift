import DrIslandCore
import SwiftUI

/// The one screen shown when the user's gist already holds a setup: use it or start over.
struct RecoveryStep: View {
    let store: OnboardingStore

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "arrow.down.doc").font(.largeTitle).accessibilityHidden(true)
            switch store.recovery {
            case .found(let existing):
                heading(existing)
                buttons(existing, use: "Usar a minha configuração")
            case .restoring:
                ProgressView()
                Text("A trazer a tua configuração…")
            case .failed(let existing, let problem):
                heading(existing)
                Label(problem, systemImage: "exclamationmark.triangle").foregroundStyle(.orange).multilineTextAlignment(.center)
                buttons(existing, use: "Tentar outra vez")
            case .restored(let needsJiraToken):
                Text("Configuração recuperada").font(.title2.bold())
                if needsJiraToken {
                    Text("O token do Jira não vai para o gist: cola-o em Definições → Jira.").multilineTextAlignment(.center)
                }
                Button("Concluir") { store.finish() }.keyboardShortcut(.defaultAction)
            case .none, .looking: EmptyView()
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder private func heading(_ existing: GistSyncClient.Existing) -> some View {
        Text("Já tens uma configuração guardada").font(.title2.bold())
        Text(
            "Está no gist de \(existing.login), alterada em "
                + existing.settings.updatedAt.formatted(date: .abbreviated, time: .shortened) + "."
        )
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
    }

    private func buttons(_ existing: GistSyncClient.Existing, use: String) -> some View {
        HStack {
            Button("Começar do zero") { store.startFresh() }
            Button(use) { Task { await store.restore(existing) } }.keyboardShortcut(.defaultAction)
        }
    }
}
