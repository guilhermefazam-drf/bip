import DrIslandCore
import SwiftUI

extension UnevenRoundedRectangle {
    /// The closed island's silhouette at an edge of the screen (nil = the top centre): square where it touches the edge,
    /// round elsewhere. Round all over while it is held in the air (`floating`); the corners animate from one to the other.
    static func island(at edge: IslandPlacement.Edge?, floating: Bool, radius: CGFloat = 10) -> UnevenRoundedRectangle {
        let top = edge == .top || edge == nil, bottom = edge == .bottom
        return UnevenRoundedRectangle(
            topLeadingRadius: floating || !(top || edge == .left) ? radius : 0,
            bottomLeadingRadius: floating || !(bottom || edge == .left) ? radius : 0,
            bottomTrailingRadius: floating || !(bottom || edge == .right) ? radius : 0,
            topTrailingRadius: floating || !(top || edge == .right) ? radius : 0, style: .continuous)
    }
}
