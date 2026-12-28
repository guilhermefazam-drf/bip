import Foundation

/// How often the sessions are read. Unlike the other cards that start a process, also with the island closed: that is
/// when a session that waits for the user goes unnoticed.
public enum SessionsPolling {
    /// As far apart as the 10 s an alert may take allow: a reading costs 0,06 s of a core, and twice that on a busy Mac.
    static let closed: TimeInterval = 9
    static let open: TimeInterval = 3
    static let longest: TimeInterval = 60

    /// `option`: the card's own switch; `hidden`: hidden in the layout; `island`: the island is on.
    public static func isNeeded(option: Bool, hidden: Bool, island: Bool) -> Bool { option && !hidden && island }

    /// Seconds between readings, after `failures` in a row that did not work.
    public static func interval(islandOpen: Bool, failures: Int) -> TimeInterval {
        min((islandOpen ? open : closed) * pow(2, Double(min(max(failures, 0), 10))), longest)
    }
}
