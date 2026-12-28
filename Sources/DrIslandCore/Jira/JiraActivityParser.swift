import Foundation

/// Parses who changed a task and when, from `GET issue/{key}?expand=changelog` and `GET issue/{key}/comment`.
enum JiraActivityParser {
    static func issue(_ data: Data) throws -> JiraActivity {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let fields = root["fields"] as? [String: Any]
        else { throw JiraError.invalidResponse }
        let histories = (root["changelog"] as? [String: Any])?["histories"] as? [[String: Any]] ?? []
        return JiraActivity(moves: histories.flatMap(moves), created: date(fields["created"]), creator: name(fields["creator"]))
    }

    static func comments(_ data: Data) throws -> [JiraActivity.Comment] {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let comments = root["comments"] as? [[String: Any]]
        else { throw JiraError.invalidResponse }
        return comments.compactMap { raw in
            date(raw["created"]).map { JiraActivity.Comment(date: $0, author: name(raw["author"])) }
        }
    }

    private static func moves(_ history: [String: Any]) -> [JiraActivity.Move] {
        guard let date = date(history["created"]) else { return [] }
        return (history["items"] as? [[String: Any]] ?? []).compactMap { item in
            let field: JiraActivity.Field
            switch item["fieldId"] as? String ?? item["field"] as? String {
            case "status": field = .status
            case "assignee": field = .assignee
            case JiraConfig.approversField: field = .approvers
            default: return nil
            }
            func names(_ key: String) -> [String] { Self.names(item[key], list: field == .approvers) }
            return JiraActivity.Move(
                field: field, date: date, author: name(history["author"]), from: names("fromString"), to: names("toString"))
        }
    }

    /// A list of people comes as one text: "[Ana Silva, Rui Costa]".
    private static func names(_ value: Any?, list: Bool) -> [String] {
        guard let text = value as? String, !text.isEmpty else { return [] }
        guard list else { return [text] }
        return text.trimmingCharacters(in: CharacterSet(charactersIn: "[]")).components(separatedBy: ", ").filter { !$0.isEmpty }
    }

    private static func date(_ value: Any?) -> Date? { (value as? String).flatMap(SprintParser.parseDate) }
    private static func name(_ value: Any?) -> String? { (value as? [String: Any])?["displayName"] as? String }
}
