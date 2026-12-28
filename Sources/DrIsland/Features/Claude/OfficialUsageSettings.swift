import DrIslandCore
import SwiftUI

extension Notification.Name {
    /// The official-value option was switched on or off.
    static let claudeFallbackChanged = Notification.Name("claudeFallbackChanged")
}

/// «Claude» › «Avançado»: the value Claude Code gives its status line, as a stand-in while the usage reading fails.
/// Turning it on changes a file of Claude Code, so it says what it will do and asks first.
struct OfficialUsageSettings: View {
    @AppStorage(SettingsKey.claudeOfficialFallback) private var enabled = false
    @State private var confirming = false
    @State private var failure: String?
    private let installer = StatusLineInstaller()

    private var isOn: Binding<Bool> {
        Binding(get: { enabled }, set: { $0 ? (confirming = true) : turnOff() })
    }

    var body: some View {
        ToggleRow(
            "Usar o valor oficial do Claude Code quando a leitura falha",
            detail: "Só chega com o Claude Code no terminal e num plano pago. Muda a status line em ~/.claude/settings.json.",
            isOn: isOn
        )
        .alert("Mudar a status line do Claude Code?", isPresented: $confirming) {
            Button("Ligar") { turnOn() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text(
                "Em ~/.claude/settings.json, o teu comando passa a receber a mesma informação através de um pequeno script do Dr Island, "
                    + "que guarda só as percentagens e as horas. A status line continua igual e fica uma cópia do ficheiro. "
                    + "Desligar a opção repõe o que estava.")
        }
        TimelineView(.periodic(from: .now, by: 10)) { context in
            LabeledContent {
                Text(state(now: context.date)).foregroundStyle(.secondary)
            } label: {
                Text("Estado")
                if enabled, FileManager.default.fileExists(atPath: installer.backupFile.path) {
                    Text("Cópia do settings.json anterior em \(short(installer.backupFile)).").textSelection(.enabled)
                }
            }
        }
        if let failure { Text(failure).font(.callout).foregroundStyle(.red) }
    }

    private func short(_ url: URL) -> String { (url.path as NSString).abbreviatingWithTildeInPath }

    private func state(now: Date) -> String {
        guard enabled else { return "Desligada" }
        guard installer.isInstalled() else { return "A status line foi mudada fora do Dr Island" }
        guard let received = OfficialUsage.load(from: installer.usageFile)?.receivedAt else { return "À espera da primeira leitura" }
        let time = received.formatted(date: .omitted, time: .shortened)
        if Calendar.current.isDate(received, inSameDayAs: now) { return "Última leitura às \(time)" }
        return "Última leitura a \(received.formatted(.dateTime.day().month())) às \(time)"
    }

    private func turnOn() {
        do {
            try installer.install()
            enabled = true
            failure = nil
            NotificationCenter.default.post(name: .claudeFallbackChanged, object: nil)
        } catch {
            fail(error)
        }
    }

    private func turnOff() {
        do {
            let removal = try installer.uninstall()
            enabled = false
            NotificationCenter.default.post(name: .claudeFallbackChanged, object: nil)
            failure =
                removal == .restored
                ? nil
                : "A status line foi mudada fora do Dr Island, por isso ficou como está. A cópia anterior está em "
                    + "\(short(installer.backupFile))."
        } catch {
            fail(error)
        }
    }

    private func fail(_ error: Error) {
        failure = (error as? StatusLineInstaller.Failure)?.message ?? error.localizedDescription
        ErrorLog.record("Claude", error: error)
    }
}
