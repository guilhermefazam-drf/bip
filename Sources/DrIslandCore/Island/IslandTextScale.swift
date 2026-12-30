import Foundation

/// How big the island's text is, as a percentage of the design's (Settings → Aparência → «Tamanho da letra»).
public enum IslandTextScale {
    public static let range: ClosedRange<Double> = 100...140
    public static let step: Double = 5
    public static let standard: Double = 100

    /// The factor for a stored percentage; one out of range (or not a number) goes to the nearest allowed.
    public static func factor(percent: Double) -> Double {
        guard percent.isFinite else { return 1 }
        return clamped(percent) / 100
    }

    /// The percentage `steps` steps up (or down) from a stored one, never out of range.
    public static func stepped(_ percent: Double, by steps: Int) -> Double {
        clamped((percent.isFinite ? percent : standard) + Double(steps) * step)
    }

    private static func clamped(_ percent: Double) -> Double {
        min(max(percent, range.lowerBound), range.upperBound)
    }
}
