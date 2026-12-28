import AppKit
import DrIslandCore
import SwiftUI

struct ContainersPage: View {
    @AppStorage(SettingsKey.containerRuntime) private var stored = ContainerRuntimeChoice.automatic.rawValue

    var body: some View {
        Form {
            Section {
                CardOffRow(.containers)
                Picker("App dos containers", selection: $stored) {
                    ForEach(ContainerRuntimeChoice.allCases, id: \.rawValue) { choice in
                        Text(isMissing(choice) ? "\(choice.title) (não instalado)" : choice.title).tag(choice.rawValue)
                    }
                }
            } header: {
                Text("Docker")
            } footer: {
                SectionNote(
                    "É a app que o card mostra e que o atalho dele abre. «Automático» usa a mesma que o comando «docker» no terminal.")
            }
        }
        .formStyle(.grouped)
    }

    private func isMissing(_ choice: ContainerRuntimeChoice) -> Bool {
        guard let id = choice.runtime?.bundleID else { return false }
        return NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) == nil
    }
}
