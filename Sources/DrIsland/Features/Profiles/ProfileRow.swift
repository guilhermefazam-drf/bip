import DrIslandCore
import SwiftUI

/// One profile in Settings → Perfis. «Editar» turns the name into a field, kept with «Guardar» or Return.
struct ProfileRow: View {
    let profile: Profile
    let isActive: Bool
    let canRemove: Bool
    let remove: () -> Void

    @State private var editing = false
    @State private var name = ""
    @FocusState private var typing: Bool

    var body: some View {
        HStack {
            Button {
                ProfileStore.activate(profile.id)
            } label: {
                HStack {
                    Image(systemName: isActive ? "largecircle.fill.circle" : "circle")
                    if !editing {
                        Text(profile.name)
                        if isActive { Text("Ativo").font(.caption).foregroundStyle(.secondary) }
                    }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isActive ? "\(profile.name), ativo" : "Ativar \(profile.name)")
            if editing {
                TextField("Nome", text: $name)
                    .labelsHidden()
                    .textFieldStyle(.roundedBorder)
                    .focused($typing)
                    .onSubmit(save)
                    .onExitCommand { editing = false }
                Button("Cancelar") { editing = false }
                Button("Guardar", action: save)
            } else {
                Spacer()
                Button("Editar") {
                    name = profile.name
                    editing = true
                    typing = true
                }
                .accessibilityLabel("Editar o nome de \(profile.name)")
                Button(action: remove) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.plain)
                .disabled(!canRemove)
                .accessibilityLabel("Apagar \(profile.name)")
            }
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty, trimmed != profile.name { ProfileStore.rename(profile.id, to: trimmed) }
        editing = false
    }
}
