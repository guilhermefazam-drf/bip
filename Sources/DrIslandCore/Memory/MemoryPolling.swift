import Foundation

/// When the memory card is read, and when what it paused has to go on without it.
public enum MemoryPolling {
    static let standard: TimeInterval = 5
    /// The CPU is the difference between two readings: the second one comes right after the first.
    static let second: TimeInterval = 1

    /// Seconds until the next reading, after `readings` of them since the island opened.
    public static func interval(readings: Int) -> TimeInterval { readings == 1 ? second : standard }

    /// With the card off (`option`), hidden in the layout or without an island there is no «Retomar» to press.
    public static func mustResume(option: Bool, hidden: Bool, island: Bool) -> Bool { !option || hidden || !island }
}
