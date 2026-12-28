import Foundation

/// Where a shown percentage comes from.
public enum UsageSource: Equatable, Sendable {
    /// The usage reading, fresh or the last one that worked.
    case api
    /// What Claude Code told its status line, received at this time.
    case official(Date)
    /// Worked out from the local logs.
    case estimate

    public var officialDate: Date? {
        if case .official(let date) = self { return date }
        return nil
    }
}

/// Which value may stand in for a usage reading that failed. Each window is judged on its own.
public enum UsageFallback {
    public static let maximumAge: TimeInterval = 30 * 60

    /// How an official value is named wherever it is shown: "valor oficial · há 4 min".
    public static func label(receivedAt: Date, now: Date) -> String {
        "valor oficial · " + SourceFreshness.age(since: receivedAt, now: now)
    }

    /// The official value of a window, when it is recent, its window has not restarted and it is newer than the last
    /// reading that worked. Nor below `lastValue` for the same window: an idle session saves its old numbers again, so
    /// the time alone does not tell how old they are.
    public static func official(
        _ window: UsageWindow?, receivedAt: Date, lastRead: Date?, lastValue: UsageWindow? = nil, now: Date
    ) -> UsageWindow? {
        guard let window, let resets = window.resetsAt, resets > now, now.timeIntervalSince(receivedAt) <= maximumAge,
            // A minute of slack for a clock that was just adjusted.
            receivedAt.timeIntervalSince(now) <= 60, lastRead.map({ receivedAt > $0 }) ?? true
        else { return nil }
        if let lastValue, let before = lastValue.resetsAt, abs(before.timeIntervalSince(resets)) <= 60,
            window.utilization < lastValue.utilization.rounded(.down)
        {
            return nil
        }
        return window
    }
}
