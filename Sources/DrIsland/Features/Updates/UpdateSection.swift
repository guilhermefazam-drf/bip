import AppKit
import DrIslandCore
import SwiftUI

/// «Acerca»: the installed version, whether there is a newer one and how to get it.
struct UpdateSection: View {
    static let command = "git pull && scripts/install.sh"

    let store: UpdateStore
    @AppStorage(SettingsKey.updateCheckEnabled) private var enabled = true
    @AppStorage(SettingsKey.updateHighlight) private var highlight = true
    @State private var copied = false

    var body: some View {
        Section("Atualizações") {
            LabeledContent("Versão instalada", value: store.installed)
            if let release = store.pending {
                LabeledContent {
                    Button("Ver versão") { store.openPage() }.accessibilityLabel("Ver a versão \(release.number) no GitHub")
                } label: {
                    Label("Versão \(release.number) disponível", systemImage: "arrow.down.circle")
                }
                LabeledContent {
                    Button(copied ? "Copiado" : "Copiar comando") { copy() }
                        .accessibilityLabel(copied ? "Comando copiado" : "Copiar o comando de atualização")
                } label: {
                    Text("Se compilas a app, na pasta do projeto:")
                    Text(Self.command).font(.caption.monospaced()).foregroundStyle(.secondary).textSelection(.enabled)
                }
            }
            LabeledContent {
                Button("Verificar agora") { store.checkNow() }.disabled(!store.canCheck || store.isChecking)
            } label: {
                status
            }
            Toggle("Verificar uma vez por dia", isOn: $enabled)
            Toggle("Destacar a versão nova na ilha", isOn: $highlight)
            SectionNote("Pergunta ao GitHub qual é a última versão, sem enviar dados teus. A app nunca se atualiza sozinha.")
        }
    }

    @ViewBuilder private var status: some View {
        if !store.canCheck {
            Text("Esta cópia não verifica.").foregroundStyle(.secondary)
        } else if store.isChecking {
            Text("A verificar…").foregroundStyle(.secondary)
        } else {
            switch store.outcome {
            case .upToDate: Text("Tens a versão mais recente.")
            case .found(let number): Text("Há a versão \(number).")
            case .failed(let why): Text(why).foregroundStyle(.secondary)
            case nil: Text("Verificar se há uma versão nova").foregroundStyle(.secondary)
            }
        }
    }

    private func copy() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(Self.command, forType: .string)
        copied = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            copied = false
        }
    }
}
