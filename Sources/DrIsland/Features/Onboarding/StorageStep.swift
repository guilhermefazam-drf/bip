import DrIslandCore
import SwiftUI

/// Where the history and the setup are kept. Nothing leaves the Mac until the person picks otherwise.
struct StorageStep: View {
    let store: OnboardingStore
    @AppStorage(SettingsKey.historySyncMode) private var modeRaw = HistorySyncMode.gist.rawValue
    @State private var oneDriveFound = !OneDriveBackup.roots().isEmpty

    private var mode: HistorySyncMode { HistorySyncMode(rawValue: modeRaw) ?? .gist }
    private var gitHubReady: Bool { store.requirement(.github).state == .ready }

    var body: some View {
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                option(.local, "laptopcomputer", "Só neste Mac", "Nada é copiado para fora.", enabled: true)
                option(
                    .gist, "lock.icloud", "No meu gist",
                    gistDetail, enabled: gitHubReady && OnboardingStore.usesGist)
                option(
                    .oneDrive, "cloud", "No OneDrive",
                    oneDriveFound ? "Só o histórico; a configuração não vai." : "Pasta do OneDrive não encontrada.",
                    enabled: oneDriveFound)
            }
            .fixedSize(horizontal: false, vertical: true)
            if mode == .local {
                warning("Sem cópia, perdes o histórico e a configuração se mudares de Mac ou reinstalares a app.")
            }
            if mode == .gist, store.declinedBackup {
                warning("A cópia antiga no gist vai ser substituída pelas escolhas novas.")
            }
        }
    }

    private var gistDetail: String {
        if !OnboardingStore.usesGist { return "Desligado nesta cópia de teste." }
        return gitHubReady ? "Histórico e configuração, num gist secreto." : "Precisa do GitHub ligado."
    }

    private func warning(_ text: String) -> some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .foregroundStyle(.orange)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.orange.opacity(0.12), in: .rect(cornerRadius: OnboardingTheme.radius))
    }

    private func option(_ value: HistorySyncMode, _ symbol: String, _ title: String, _ detail: String, enabled: Bool) -> some View {
        ChoiceCard(symbol: symbol, title: title, detail: detail, selected: mode == value) { store.choose(value) }
            .disabled(!enabled)
            .opacity(enabled ? 1 : 0.5)
    }
}
