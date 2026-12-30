import DrIslandCore
import SwiftUI

/// Optional profiles, by name only: each starts as what was chosen in the steps before.
struct ProfilesStep: View {
    @AppStorage(SettingsKey.profiles) private var stored = ""
    @State private var name = ""
    @State private var removing: Profile?

    var body: some View {
        let list = ProfileList.decode(stored)
        VStack(alignment: .leading, spacing: 12) {
            OnboardingCard {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Um perfil guarda os cards, o aspeto e os avisos, por exemplo um para «Dev» e outro para «Review».")
                        .foregroundStyle(.secondary)
                    HStack {
                        TextField("Nome do perfil", text: $name, prompt: Text("Review"))
                            .textFieldStyle(.roundedBorder)
                            .onSubmit(create)
                        Button("Criar perfil", action: create)
                            .buttonStyle(.borderedProminent)
                            .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    .controlSize(.large)
                }
            }
            if let removing {
                OnboardingCard {
                    HStack {
                        Text("Apagar o perfil «\(removing.name)»?")
                        Spacer()
                        Button("Cancelar") { self.removing = nil }
                        Button("Apagar", role: .destructive) {
                            ProfileStore.remove(removing.id)
                            self.removing = nil
                        }
                    }
                }
            }
            if let list {
                ForEach(list.profiles) { profile in
                    OnboardingCard(selected: profile.id == list.activeID) {
                        ProfileRow(
                            profile: profile, isActive: profile.id == list.activeID, canRemove: list.profiles.count > 1,
                            remove: { removing = profile })
                    }
                }
                Text("Cada um começa igual ao que escolheste; muda-o depois de o ativar.").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func create() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        ProfileStore.add(name: name)
        name = ""
    }
}
