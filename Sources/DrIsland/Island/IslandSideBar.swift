import DrIslandCore
import SwiftUI

/// The closed island on a side of the screen: a short black column against the edge, with the Claude border filling
/// round it.
struct IslandSideBar: View {
    let claudeColor: Color
    /// The 5-hour session used, nil before the first reading (no border fill then).
    let claudeFraction: Double?
    /// Against the left edge (square corners on that side) or the right one.
    let leftEdge: Bool
    var thickness: CGFloat = 3
    /// The alert pulse, in the change's colour, while it flashes.
    var pulseColor: Color = .clear
    var pulseOpacity: Double = 0
    /// Held in the air: round all over, with a shadow.
    var lifted = false
    /// The black column's size while it is still turning into this shape (nil = it has); nothing else shows until then.
    var shape: CGSize?

    var body: some View {
        let outline = UnevenRoundedRectangle.island(at: leftEdge ? .left : .right, floating: lifted, radius: 12)
        let ring = SideBarRing(leftEdge: leftEdge, closed: lifted, flare: SideShoulders.reach)
        Color.clear
            .frame(width: IslandPlacement.sideBarSize.width, height: IslandPlacement.sideBarSize.height)
            .background {
                outline.fill(Color.black).shadow(color: .black.opacity(lifted ? 0.45 : 0), radius: 14, y: 7)
                    .frame(
                        width: shape?.width ?? IslandPlacement.sideBarSize.width,
                        height: shape?.height ?? IslandPlacement.sideBarSize.height)
            }
            .background {
                // Joins the column to the screen's edge, like the notch's own corners.
                SideShoulders(leftEdge: leftEdge).fill(Color.black).opacity(lifted || shape != nil ? 0 : 1)
            }
            .overlay {
                ZStack {
                    ring.stroke(Color.white.opacity(0.14), lineWidth: thickness)
                    if let claudeFraction, claudeFraction > 0.001 {
                        ring.trim(from: 0, to: claudeFraction)
                            .stroke(claudeColor, style: StrokeStyle(lineWidth: thickness, lineCap: .round))
                            .shadow(color: claudeColor.opacity(0.5), radius: 3)
                    }
                    ring.stroke(pulseColor, style: StrokeStyle(lineWidth: thickness + 1.5))
                        .shadow(color: pulseColor.opacity(0.9), radius: 7)
                        .opacity(pulseOpacity)
                }
                .opacity(shape == nil ? 1 : 0)
            }
    }
}
