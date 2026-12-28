import Foundation

/// How often the containers are read: each reading starts a process, so only while the card is in sight.
public enum ContainersPolling {
    public static let standard: TimeInterval = 5
    static let longest: TimeInterval = 60
    /// While the runtime opens, to show the containers as soon as it answers.
    static let opening: TimeInterval = 2

    /// `option`: the card's own switch; `hidden`: hidden in the layout.
    public static func isNeeded(islandOpen: Bool, option: Bool, hidden: Bool) -> Bool { islandOpen && option && !hidden }

    /// Seconds until the next reading, after `failures` readings in a row that did not work.
    public static func interval(failures: Int, opening isOpening: Bool = false) -> TimeInterval {
        if isOpening { return opening }
        return min(standard * pow(2, Double(min(max(failures, 0), 10))), longest)
    }
}
