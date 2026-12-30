import DrIslandCore
import SwiftUI

/// The Jira account, inside its card. The token only ever goes to the Keychain.
struct JiraConnectionFields: View {
    /// Runs after the token is saved, to check the connection again.
    let saved: () -> Void
    @AppStorage(SettingsKey.jiraSite) private var site = ""
    @AppStorage(SettingsKey.jiraEmail) private var email = ""
    @State private var token = ""
    @State private var hasToken = SecretStore.exists(account: Settings.jiraTokenAccount)
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                TextField("Site", text: $site, prompt: Text("empresa.atlassian.net")).accessibilityLabel("Site do Jira")
                TextField("Email", text: $email, prompt: Text("nome@empresa.pt")).accessibilityLabel("Email da conta")
            }
            HStack {
                SecureField("Token", text: $token, prompt: Text(hasToken ? "token guardado no Keychain" : "cola o token aqui"))
                    .accessibilityLabel("Token da API")
                    .onSubmit(save)
                Button("Guardar e verificar", action: save)
            }
            Link("Criar um token na Atlassian", destination: URL(string: "https://id.atlassian.com/manage-profile/security/api-tokens")!)
                .font(.caption)
            if let problem { Text(problem).font(.caption).foregroundStyle(.orange) }
        }
        .textFieldStyle(.roundedBorder)
        .labelsHidden()
    }

    private func save() {
        let value = token.trimmingCharacters(in: .whitespacesAndNewlines)
        if !value.isEmpty {
            do {
                try SecretStore.write(value, account: Settings.jiraTokenAccount)
                token = ""
                hasToken = true
                problem = nil
                NotificationCenter.default.post(name: .jiraTokenChanged, object: nil)
            } catch {
                problem = "Não foi possível guardar no Keychain: \(error)"
                return
            }
        }
        saved()
    }
}
