import Foundation

/// Where the three parts of the island's footer go: the shortcuts at the left, the logos at the right and the player in
/// the middle of the island, moved aside when one of the ends is in its way.
public enum FooterPlacement {
    /// The narrowest row that holds them side by side; an empty part (0) takes no gap.
    public static func width(leading: Double, player: Double, trailing: Double, gap: Double) -> Double {
        let parts = [leading, player, trailing].filter { $0 > 0 }
        return parts.reduce(0, +) + gap * Double(max(parts.count - 1, 0))
    }

    /// The player's left edge in a row of `width`.
    public static func playerX(width: Double, leading: Double, player: Double, trailing: Double, gap: Double) -> Double {
        let lowest = leading > 0 ? leading + gap : 0
        let highest = width - player - (trailing > 0 ? trailing + gap : 0)
        return max(lowest, min((width - player) / 2, highest))
    }
}
