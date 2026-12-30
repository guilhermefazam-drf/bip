import DrIslandCore
import SwiftUI

struct GeneralPage: View {
    let sync: HistorySyncStore
    @AppStorage(SettingsKey.showIsland) private var showIsland = true
    @AppStorage(SettingsKey.expandOnHover) private var expandOnHover = true
    @AppStorage(SettingsKey.launchBip) private var launchBip = false
    @AppStorage(SettingsKey.hotKey) private var hotKey = HotKeyOption.default.rawValue
    @AppStorage(SettingsKey.densityHotKey) private var densityHotKey = HotKeyOption.off.rawValue
    @AppStorage(SettingsKey.profileHotKey) private var profileHotKey = HotKeyOption.off.rawValue
    @AppStorage(SettingsKey.showOnAllScreens) private var showOnAllScreens = true
    @AppStorage(SettingsKey.targetScreen) private var targetScreen = "notch"
    @AppStorage(SettingsKey.menuBarText) private var menuBarText = false
    @State private var launchAtLogin = LoginItem.isEnabled
    @State private var launchError: String?

    var body: some View {
        Form {
            Section {
                ToggleRow(
                    "Abrir ao iniciar sessão no Mac",
                    detail: LoginItem.isAvailable ? nil : "Indisponível nesta cópia: só na app instalada.", isOn: $launchAtLogin
                )
                .disabled(!LoginItem.isAvailable)
                .onChange(of: launchAtLogin) { _, enabled in setLaunchAtLogin(enabled) }
                if let launchError { Text(launchError).font(.caption).foregroundStyle(.red) }
                ToggleRow("Mostrar a ilha", detail: "Desligada, a app fica só na barra de menu.", isOn: $showIsland)
                ToggleRow("Abrir ao passar o rato no notch", isOn: $expandOnHover)
                ToggleRow(
                    "Bip no arranque", detail: "Um «bip-bip» de monitor de hospital no fim da animação. Calado nas horas de silêncio.",
                    isOn: $launchBip)
                ToggleRow("Uso do Claude na barra de menu", detail: "A percentagem da sessão, ao lado do ícone.", isOn: $menuBarText)
            }
            Section("Ecrãs") {
                ToggleRow("Mostrar em todos os ecrãs", detail: "Sem notch, a ilha é uma pílula no topo.", isOn: $showOnAllScreens)
                if showOnAllScreens {
                    ScreenToggles()
                } else {
                    Picker("Mostrar só no ecrã", selection: $targetScreen) {
                        Text("Com notch (automático)").tag("notch")
                        Text("Principal").tag("main")
                    }
                }
                ScreenPlacementRows()
            }
            Section("Atalhos de teclado") {
                hotKeyPicker("Abrir e fechar a ilha", selection: $hotKey, taken: [densityHotKey, profileHotKey])
                hotKeyPicker("Trocar entre Normal e Compacto", selection: $densityHotKey, taken: [hotKey, profileHotKey])
            }
            BackupSection(sync: sync)
            Section("Assistente de arranque") {
                LabeledContent("Voltar a percorrer a configuração inicial") {
                    Button("Abrir o assistente") { NotificationCenter.default.post(name: .openOnboarding, object: nil) }
                }
            }
        }
        .formStyle(.grouped)
    }

    /// Two shortcuts cannot be the same: the others' combinations are not selectable.
    private func hotKeyPicker(_ title: String, selection: Binding<String>, taken: [String]) -> some View {
        Picker(title, selection: selection) {
            ForEach(HotKeyOption.allCases, id: \.rawValue) { option in
                Text(option.title).tag(option.rawValue)
                    .selectionDisabled(option != .off && taken.contains(option.rawValue))
            }
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        // Also called when a failed change puts the switch back: `setEnabled` has nothing to do then.
        do {
            try LoginItem.setEnabled(enabled)
            launchError = nil
        } catch {
            launchError = "Não foi possível alterar: \(error.localizedDescription)"
            launchAtLogin = LoginItem.isEnabled
        }
    }
}
