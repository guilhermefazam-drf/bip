import Foundation

/// Compares each reading of the sessions with the one before: what the card lists, how many wait for the user and which
/// changes are worth an alert. A reading that failed is simply not given to it, so everything stays as it was.
public struct SessionTracker: Equatable, Sendable {
    /// Rows on the card; the rest is only counted.
    public static let limit = 5
    /// Work has to take longer than this for its end to be worth an alert.
    static let longWork: TimeInterval = 60
    /// How long what ended stays on the card.
    static let retention: TimeInterval = 3600

    public private(set) var entries: [SessionEntry] = []
    /// The ones that did not fit.
    public private(set) var hiddenCount = 0
    public private(set) var waitingCount = 0
    public private(set) var workingCount = 0

    /// Whether there was a reading that worked.
    public var hasRead: Bool { records != nil }

    /// Whether this session is still stopped on the user, also when it did not fit on the card.
    public func isWaiting(_ id: AgentSession.ID) -> Bool { records?[id]?.session.state == .waiting }

    private struct Record: Equatable {
        var session: AgentSession
        /// When its state was first seen.
        var seen: Date
        /// `seen` is a change, and not just the first reading.
        var changed: Bool
        /// Since when it has been working without stopping.
        var workingSince: Date?
        /// Ended long ago, before the first reading, and still listed by Claude Code.
        var isOld = false
    }

    /// By session; nil before the first reading.
    private var records: [String: Record]?

    public init() {}

    /// Takes a reading and hands back the sessions whose new state deserves an alert.
    /// - Parameter afterPause: the first one after the Mac was locked, asleep or with its screens off. What ended meanwhile
    ///   is no news by now, but what waits for the user still is.
    public mutating func read(_ sessions: [AgentSession], at now: Date, afterPause: Bool = false) -> [AgentSession] {
        let previous = records
        var current: [String: Record] = [:]
        var alerts: [AgentSession] = []
        for session in sessions {
            let working = session.state == .working ? now : nil
            guard let previous else {
                current[session.id] = Record(
                    session: session, seen: now, changed: false, workingSince: working, isOld: session.pid == nil && session.hasEnded)
                continue
            }
            guard var record = previous[session.id], record.session.state == session.state else {
                current[session.id] = Record(session: session, seen: now, changed: true, workingSince: working)
                let worked = previous[session.id]?.workingSince.map { now.timeIntervalSince($0) } ?? 0
                if session.state == .waiting || (session.hasEnded && worked > Self.longWork && !afterPause) { alerts.append(session) }
                continue
            }
            record.session = session
            current[session.id] = record
        }
        records = current
        list(current.values, at: now)
        return alerts
    }

    private mutating func list(_ records: some Collection<Record>, at now: Date) {
        let shown = records.filter { record in
            !record.session.hasEnded || (!record.isOld && now.timeIntervalSince(record.seen) < Self.retention)
        }
        .sorted { a, b in
            if a.session.state != b.session.state { return a.session.state.rawValue < b.session.state.rawValue }
            if a.seen != b.seen { return a.seen > b.seen }
            if a.session.startedAt != b.session.startedAt { return a.session.startedAt > b.session.startedAt }
            return a.session.id < b.session.id
        }
        entries = shown.prefix(Self.limit).map { SessionEntry(session: $0.session, since: $0.changed ? $0.seen : nil) }
        hiddenCount = max(shown.count - Self.limit, 0)
        waitingCount = shown.count { $0.session.state == .waiting }
        workingCount = shown.count { $0.session.state == .working }
    }
}

extension AgentSession {
    fileprivate var hasEnded: Bool { state == .done || state == .failed }
}
