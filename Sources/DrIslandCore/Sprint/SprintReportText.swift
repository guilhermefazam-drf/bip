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
