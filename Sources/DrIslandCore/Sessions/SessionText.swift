import Foundation

/// What the card says about a session.
public enum SessionText {
    public static func state(_ state: AgentSession.State) -> String {
        switch state {
        case .waiting: "à tua espera"
        case .working: "a trabalhar"
        case .done: "terminou"
        case .failed: "falhou"
        }
    }

    public static func reason(_ reason: AgentSession.Reason) -> String {
        switch reason {
        case .permission: "Pede autorização"
        case .input: "Fez uma pergunta"
        case .sandbox: "Pede acesso fora da sandbox"
        case .worker: "Um agente pede autorização"
        case .dialog: "Tem uma janela por responder"
        case .other: "Precisa de ti"
        }
    }

    /// How long it has been like that, or nil when that is not known.
    public static func time(since: Date?, now: Date) -> String? {
        guard let since else { return nil }
        let minutes = Int(max(now.timeIntervalSince(since), 0)) / 60
        if minutes < 1 { return "agora" }
        if minutes < 60 { return "\(minutes) min" }
        if minutes < 24 * 60 { return "\(minutes / 60) h" }
        return "\(minutes / (24 * 60)) d"
    }

    /// The header's count: who waits matters more than who works.
    public static func summary(waiting: Int, working: Int) -> String? {
        if waiting > 0 { return "\(waiting) à tua espera" }
        return working > 0 ? "\(working) a trabalhar" : nil
    }

    /// What a click on the row does.
    public static func action(_ session: AgentSession) -> String {
        session.attachID == nil ? "Clica para ires à app onde corre" : "Clica para copiar o comando que a abre no terminal"
    }

    /// The closed island's mark, for VoiceOver.
    public static func waiting(_ count: Int) -> String {
        count == 1 ? "1 sessão do Claude à tua espera" : "\(count) sessões do Claude à tua espera"
    }

    /// The ones that did not fit.
    public static func hidden(_ count: Int) -> String? {
        count > 0 ? "+\(count) não \(count == 1 ? "listada" : "listadas")" : nil
    }

    /// The whole row for VoiceOver.
    public static func spoken(_ entry: SessionEntry, now: Date) -> String {
        let session = entry.session
        let time = time(since: entry.since, now: now).map { $0 == "agora" ? $0 : "há \($0)" }
        return [session.project, session.name, state(session.state), time, session.reason.map(reason)].compactMap { $0 }
            .joined(separator: ", ")
    }
}
