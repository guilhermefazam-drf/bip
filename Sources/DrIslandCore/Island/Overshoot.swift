import Foundation

/// How far a spring may take the island past its open size: the window only keeps so much room around it, and whatever
/// goes beyond would be cut off square.
public enum Overshoot {
    /// The size at `progress` between `from` and `to`. Up to `to` it is the plain interpolation; past it, it closes in on
    /// `limit` points beyond without ever getting there, starting at the same speed so nothing jumps.
    public static func size(from: CGFloat, to: CGFloat, progress: CGFloat, limit: CGFloat) -> CGFloat {
        let value = from + (to - from) * progress
        let excess = value - max(from, to)
        guard excess > 0, limit > 0 else { return excess > 0 ? max(from, to) : value }
        return max(from, to) + limit * (1 - exp(-excess / limit))
    }
}
