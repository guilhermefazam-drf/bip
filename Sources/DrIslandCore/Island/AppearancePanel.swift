import Foundation

/// The panel above the tiles in the island's «Editar» mode (columns, theme and size): which control goes in each
/// row and how tall it is. Free of UI, so the island's height and the drawing agree.
public enum AppearancePanel {
    public enum Control: CaseIterable, Sendable {
        case columns, theme, style, density, textSize, glass, arrange, restore, settings
    }

    /// Space between two rows (pt).
    public static let rowGap: Double = 6
    /// The smallest click target.
    public static let minimumRow: Double = 24

    /// A compact bar: two rows from two columns on; in one column the choices go two by two over three rows, with
    /// the actions on a row of their own.
    public static func rows(columns: Int) -> [[Control]] {
        columns <= 1
            ? [[.columns, .theme], [.style, .density], [.textSize, .glass], [.arrange, .restore, .settings]]
            : [[.columns, .theme, .style, .density], [.textSize, .glass, .arrange, .restore, .settings]]
    }

    public static func rowHeight(_ m: IslandMetrics) -> Double { max(minimumRow, m.tile) }

    /// The panel's card: its rows and the gaps between them, inside the density's card padding.
    public static func height(columns: Int, metrics m: IslandMetrics) -> Double {
        let count = Double(rows(columns: columns).count)
        return m.card(count * rowHeight(m) + (count - 1) * rowGap)
    }
}
