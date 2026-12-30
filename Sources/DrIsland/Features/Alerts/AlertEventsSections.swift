import DrIslandCore
import SwiftUI

/// «Avisos» › what counts as a change worth telling, and the PRs and repositories silenced from the island.
struct AlertEventsSections: View {
    @AppStorage(SettingsKey.alertComments) private var comments = true
    @AppStorage(SettingsKey.alertMerged) private var merged = true
    @AppStorage(SettingsKey.alertOnClose) private var onClose = false
    @AppStorage(SettingsKey.alertCIStarted) private var ciStarted = false
    @AppStorage(SettingsKey.alertJira) private var jira = true
    @AppStorage(SettingsKey.alertSprintRisk) private var sprintRisk = true
    @AppStorage(SettingsKey.claudeNewSessionNotice) private var newSession = true
    @AppStorage(SettingsKey.sessionAlerts) private var sessions = true
    private var cards = CardSwitches()
    @AppStorage(SettingsKey.briefingAuto) private var briefingAuto = true
    @AppStorage(SettingsKey.prMutes) private var mutesJSON = "[]"

    init() {}

    var body: some View {
        let hasSessions = cards.current(.sessions).isOn
        Section {
            LabeledContent {
                Text("Sempre").foregroundStyle(.secondary)
            } label: {
                Text("O essencial dos PRs")
                Text("Reviews pedidos, CI que passa ou falha, aprovações, alterações pedidas, conflitos e CodeRabbit.")
            }
            ToggleRow("Comentários e menções", isOn: $comments)
            ToggleRow("Merge de um PR teu", isOn: $merged)
            ToggleRow("CI a começar", detail: "A cada push num PR teu.", isOn: $ciStarted)
            ToggleRow("PRs que saem da lista", detail: "Fechados sem merge, ou um review que deixa de ser pedido.", isOn: $onClose)
            ToggleRow("Mudanças no Jira", detail: "Tasks novas, estados, comentários e aprovadores.", isOn: $jira)
            ToggleRow(
                "Sprint em risco",
                detail: "Uma vez por dia útil: a previsão não fecha, entra âmbito ou há tasks bloqueadas ou paradas.", isOn: $sprintRisk)
            ToggleRow("Sessão nova do Claude", isOn: $newSession)
            ToggleRow(
                "Sessões do Claude Code",
                detail: hasSessions
                    ? "Quando uma fica à tua espera, ou acaba mais de 1 minuto de trabalho." : "Liga primeiro o card «Sessões», em Cards.",
                isOn: $sessions
            )
            .disabled(!hasSessions)
            ToggleRow("Resumo do dia", detail: "De manhã, o que mudou desde que viste a ilha.", isOn: $briefingAuto)
        } header: {
            Text("O que avisar")
        }
        Section {
            let mutes = PRMutes.active(PRMutes.decode(mutesJSON))
            if mutes.isEmpty {
                Text("Nenhum. Para silenciar um PR, clica nele com o botão direito na ilha.").foregroundStyle(.secondary)
            }
            ForEach(mutes) { mute in
                HStack {
                    Image(systemName: mute.key.hasPrefix("repo:") ? "folder" : "arrow.triangle.pull").foregroundStyle(.secondary)
                    VStack(alignment: .leading) {
                        Text(mute.label)
                        Text(mute.until.map { "até \($0.formatted(date: .abbreviated, time: .shortened))" } ?? "até reativares")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Reativar") { mutesJSON = PRMutes.encode(PRMutes.removing(key: mute.key, from: mutes)) }
                }
            }
        } header: {
            Text("PRs e repositórios silenciados")
        }
    }
}
