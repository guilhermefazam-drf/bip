import Foundation

/// When each card comes in as the island opens: one after the other, column by column from the top, left to right.
public enum EntranceOrder {
    /// The pause between one card and the next, at speed 1.
    public static let step: TimeInterval = 0.03
    /// However many cards there are, the last starts this long after the first at most.
    public static let longest: TimeInterval = 0.25

    /// Seconds between the first card and the one at `index`, at speed 1.
    public static func delay(index: Int, count: Int) -> TimeInterval {
        guard count > 1, index > 0 else { return 0 }
        return Double(min(index, count - 1)) * min(step, longest / Double(count - 1))
    }

    /// The index of each column's first card, after `leading` cards that come before the columns.
    public static func starts(columns: [Int], leading: Int = 0) -> [Int] {
        var next = leading
        return columns.map { count in
            defer { next += count }
            return next
        }
    }
}
