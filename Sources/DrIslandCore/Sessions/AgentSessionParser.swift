import Foundation

/// Reads what `claude agents --json --all` prints. The fields belong to Claude Code: an entry or a value that is not
/// known is left out, and only an answer with nothing recognisable in it is an error.
public enum AgentSessionParser {
    /// Another version of Claude Code, older or newer than what this understands. It does not carry the answer, which
    /// may have the names of the sessions.
    public struct UnknownFormat: Error, Equatable {}

    public static func parse(_ data: Data) throws -> [AgentSession] {
        guard let answer = try? JSONSerialization.jsonObject(with: data) as? [Any] else { throw UnknownFormat() }
        let entries = answer.compactMap { $0 as? [String: Any] }.filter { $0["cwd"] is String && $0["kind"] is String }
        guard answer.isEmpty || !entries.isEmpty else { throw UnknownFormat() }
        var known: Set<String> = []
        return entries.compactMap(session).filter { known.insert($0.id).inserted }
    }

    private static func session(_ entry: [String: Any]) -> AgentSession? {
        guard let cwd = entry["cwd"] as? String, let state = state(entry) else { return nil }
        let pid = (entry["pid"] as? Int).flatMap(Int32.init(exactly:))
        let started = entry["startedAt"] as? Int ?? 0
        let attachID = entry["kind"] as? String == "background" ? entry["id"] as? String : nil
        guard let id = attachID ?? pid.map({ "\($0)-\(started)" }) else { return nil }
        let name = (entry["name"] as? String)?.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return AgentSession(
            id: id, project: URL(fileURLWithPath: cwd).lastPathComponent, name: name?.isEmpty == false ? name : nil, state: state,
            reason: state == .waiting ? (entry["waitingFor"] as? String).map(reason) : nil,
            startedAt: Date(timeIntervalSince1970: Double(started) / 1000), pid: pid, attachID: attachID)
    }

    /// `state` is the task's, only in the background; `status` is what the process is doing right now.
    private static func state(_ entry: [String: Any]) -> AgentSession.State? {
        let status = entry["status"] as? String
        if status == "waiting" { return .waiting }
        guard let state = entry["state"] as? String else {
            return switch status {
            case "busy": .working
            case "idle": .done
            default: nil
            }
        }
        return switch state {
        case "blocked": .waiting
        case "working": .working
        case "done": .done
        case "failed": .failed
        default: nil
        }
    }

    private static func reason(_ text: String) -> AgentSession.Reason {
        switch text {
        case "permission prompt": .permission
        case "input needed": .input
        case "sandbox request": .sandbox
        case "worker request": .worker
        case "dialog open": .dialog
        default: .other
        }
    }
}
