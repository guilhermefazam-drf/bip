import CoreGraphics

/// Sizes of what grows out of the closed pill, to the left, while music plays: the bars and the play/pause button. Only on
/// screens without a notch: beside a notch it would cover the menus of the app in front.
public enum PlayingWing {
    public static let padding: CGFloat = 10
    public static let spacing: CGFloat = 8
    public static let barCount = 7
    public static let barWidth: CGFloat = 2.5
    public static let barGap: CGFloat = 2
    public static let bars = CGSize(width: CGFloat(barCount) * barWidth + CGFloat(barCount - 1) * barGap, height: 18)
    /// How long the button stays after pausing from the island, so that it can start the music again.
    public static let holdAfterPause: Double = 15

    /// The play/pause button's side: as big as the notch leaves room for.
    public static func button(notchHeight: CGFloat) -> CGFloat { min(max(notchHeight - 10, 16), 26) }

    /// The room it takes beside the closed island: none on a notch, where only the aurora shows.
    public static func width(beside metrics: NotchMetrics) -> CGFloat {
        metrics.hasNotch ? 0 : width(notchHeight: metrics.height)
    }

    public static func width(notchHeight: CGFloat) -> CGFloat {
        padding + bars.width + spacing + button(notchHeight: notchHeight) + padding
    }
}
