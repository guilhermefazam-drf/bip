import Foundation

/// The percentages Claude Code gave its status line, as the capture script saved them.
public struct OfficialUsage: Equatable, Sendable {
    public let session: UsageWindow?
    public let weekly: UsageWindow?
    public let receivedAt: Date

    public init(session: UsageWindow?, weekly: UsageWindow?, receivedAt: Date) {
        self.session = session
        self.weekly = weekly
        self.receivedAt = receivedAt
    }

    /// Nil for anything but that file: cut short, without a time or without any window.
    public static func parse(_ data: Data) -> OfficialUsage? {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
            let received = (root["received_at"] as? NSNumber)?.doubleValue
        else { return nil }
        func window(_ key: String) -> UsageWindow? {
            guard let values = root[key] as? [String: Any], let used = (values["used_percentage"] as? NSNumber)?.doubleValue,
                used >= 0
            else { return nil }
            let resets = (values["resets_at"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue) }
            return UsageWindow(utilization: used, resetsAt: resets)
        }
        let session = window("five_hour")
        let weekly = window("seven_day")
        guard session != nil || weekly != nil else { return nil }
        return OfficialUsage(session: session, weekly: weekly, receivedAt: Date(timeIntervalSince1970: received))
    }

    public static func load(from file: URL) -> OfficialUsage? { (try? Data(contentsOf: file)).flatMap(parse) }
}
