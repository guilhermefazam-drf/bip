import Foundation

/// The «Gestão» reports as text to paste into Slack: the same content as on screen.
public enum SprintReportText {
    public static func daily(_ daily: SprintDigest.Daily, sprint: String) -> String {
        join(
            title: "Daily · \(sprint)",
            sections: [
                ("Concluído \(daily.sinceLabel)", daily.done.map(line)),
                ("Em curso", daily.inProgress.map(line)),
                ("Parado há 3 ou mais dias", daily.stuck.map(line)),
                ("Bloqueado", daily.blocked.map(line)),
            ])
    }

    public static func closing(
        _ closing: SprintDigest.Closing, unit: MetricUnit, sprint: String, locale: Locale = .current
    ) -> String {
        join(
            title: "Fecho · \(sprint)" + (closing.isProvisional ? " (provisório)" : ""),
            sections: [
                ("Balanço", balance(closing, unit: unit, locale: locale)),
                (carriedTitle(closing), closing.carried.map(line)),
                ("Bugs durante a sprint", [bugs(closing)]),
            ])
    }

    /// Planned against done and what came in after the start.
    public static func balance(_ closing: SprintDigest.Closing, unit: MetricUnit, locale: Locale = .current) -> [String] {
        func number(_ value: Double) -> String { SprintNumber.format(value, locale: locale) }
        let points = unit == .points
        let planned = points ? "\(number(closing.planned)) pts planeados" : "\(number(closing.planned)) tasks planeadas"
        var done = "\(number(closing.completed)) \(points ? "concluídos" : "concluídas")"
        if closing.planned > 0 { done += " (\(Int((closing.completed / closing.planned * 100).rounded()))%)" }
        let added =
            closing.added > 0
            ? "\(number(closing.added)) \(points ? "pts" : "tasks") entraram depois do início" : "nada entrou depois do início"
        return ["\(planned), \(done)", added]
    }

    public static func carriedTitle(_ closing: SprintDigest.Closing) -> String {
        closing.isProvisional ? "Por concluir" : "Transitou"
    }

    public static func bugs(_ closing: SprintDigest.Closing) -> String {
        guard let created = closing.bugsCreated, let resolved = closing.bugsResolved else { return "não foi possível ler os bugs" }
        return "\(created) \(created == 1 ? "criado" : "criados"), \(resolved) \(resolved == 1 ? "resolvido" : "resolvidos")"
    }

    /// «A-2 Pagamentos (Em curso, há 4 d)»; the part in brackets only for tasks listed for how long they waited.
    static func line(_ item: SprintDigest.Item) -> String {
        var text = item.summary.isEmpty ? item.key : "\(item.key) \(safe(item.summary))"
        if let days = item.days { text += " (\(item.statusName), há \(Int(days.rounded())) d)" }
        return text
    }

    /// One line, and no channel-wide mention out of a task title.
    static func safe(_ text: String) -> String {
        var result = text.components(separatedBy: .newlines).joined(separator: " ")
        for mention in ["channel", "here", "everyone"] {
            result = result.replacingOccurrences(of: "@\(mention)", with: "@\u{200B}\(mention)")
        }
        return result
    }

    static func join(title: String, sections: [(String, [String])]) -> String {
        let blocks = sections.map { name, lines in
            "*\(name)*\n" + (lines.isEmpty ? ["nada"] : lines).map { "• \($0)" }.joined(separator: "\n")
        }
        return (["*\(safe(title))*"] + blocks).joined(separator: "\n\n")
    }
}
