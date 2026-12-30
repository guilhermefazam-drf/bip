import Charts
import DrIslandCore
import SwiftUI

/// The «Brilho» chart language of «Hoje» and «Uso do Claude»: data in the theme's colours with a soft glow of the same colour,
/// rounded bars where only the ones that matter (now, peak) are fully lit and the rest dimmed, and quiet grids. Light themes keep the colours but drop most of the glow, which only reads on a
/// dark plot.
enum ChartGlow {
    /// Opacity of the bars that are not the focus.
    static let dimmed = 0.45
    static func radius(_ palette: IslandPalette, _ base: CGFloat) -> CGFloat { palette.isLight ? base * 0.35 : base }
    static func strength(_ palette: IslandPalette) -> Double { palette.isLight ? 0.3 : 0.8 }
    static func grid(_ palette: IslandPalette) -> Color { Color(palette.text).opacity(0.06) }
}

extension View {
    /// A soft halo of `color` around the view.
    func glow(_ color: Color, _ palette: IslandPalette, radius: CGFloat = 4) -> some View {
        shadow(color: color.opacity(ChartGlow.strength(palette)), radius: ChartGlow.radius(palette, radius))
    }
}

extension ChartContent {
    /// A soft halo of `color` around the mark.
    func glow(_ color: Color, _ palette: IslandPalette, radius: CGFloat = 4) -> some ChartContent {
        shadow(color: color.opacity(ChartGlow.strength(palette)), radius: ChartGlow.radius(palette, radius))
    }
}
