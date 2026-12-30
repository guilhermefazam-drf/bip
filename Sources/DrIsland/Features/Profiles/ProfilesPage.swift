import DrIslandCore
import SwiftUI

/// Settings → Perfis: create, rename, remove and turn on a profile.
struct ProfilesPage: View {
    @AppStorage(SettingsKey.profiles) private var stored = ""
    @AppStorage(SettingsKey.hotKey) private var hotKey = HotKeyOption.default.rawValue
    @AppStorage(SettingsKey.densityHotKey) private var densityHotKey = HotKeyOption.off.rawValue
    @AppStorage(SettingsKey.profileHotKey) private var profileHotKey = HotKeyOption.off.rawValue
    @State private var newName = ""
    @State private var removing: Profile?

    var body: some View {
        // Reading `stored` redraws the page after every change; the store decides what an empty value means.
        let list = ProfileList.decode(stored) ?? ProfileStore.list
        Form {
            Section("Perfis") {
                ForEach(list.profiles) { profile in
                    ProfileRow(
                        profile: profile, isActive: profile.id == list.activeID, canRemove: list.profiles.count > 1,
                        remove: { removing = profile }
                    )
                }
                SectionNote(
                    "Cada perfil guarda os cards e a disposição, o tema e tamanho, o que os cards mostram e os avisos. "
                        + "O que mudares nas Definições ou na ilha fica no perfil ativo.")
            }
            Section("Novo perfil") {
                HStack {
                    TextField("Nome", text: $newName, prompt: Text("Review"))
                    Button("Criar", action: create)
                }
                SectionNote("Começa como uma cópia do perfil ativo e passa a ser o ativo.")
            }
            Section("Atalho de teclado") {
                Picker("Passar ao perfil seguinte", selection: $profileHotKey) {
                    ForEach(HotKeyOption.allCases, id: \.rawValue) { option in
                        Text(option.title).tag(option.rawValue)
                            .selectionDisabled(option != .off && [hotKey, densityHotKey].contains(option.rawValue))
                    }
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog(
            "Apagar o perfil «\(removing?.name ?? "")»?",
            isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })
        ) {
            Button("Apagar", role: .destructive) {
                if let removing { ProfileStore.remove(removing.id) }
                removing = nil
            }
        }
    }

    private func create() {
        ProfileStore.add(name: newName)
        newName = ""
    }
}
