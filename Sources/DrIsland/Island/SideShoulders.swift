import SwiftUI

/// The two concave corners that join the side bar to the screen's edge, above and below it (`IslandShoulders`, turned on
/// its side). Drawn in the bar's frame; they reach `radius` past its top and bottom.
struct SideShoulders: Shape {
    /// How far past the bar each one goes.
    static let reach: CGFloat = 10

    let leftEdge: Bool
    var radius = SideShoulders.reach

    func path(in rect: CGRect) -> Path {
        let edge = leftEdge ? rect.minX : rect.maxX
        let inner = leftEdge ? edge + radius : edge - radius
        var p = Path()
        for (end, out) in [(rect.minY, -radius), (rect.maxY, radius)] {
            p.move(to: CGPoint(x: edge, y: end + out))
            p.addLine(to: CGPoint(x: edge, y: end))
            p.addLine(to: CGPoint(x: inner, y: end))
            p.addQuadCurve(to: CGPoint(x: edge, y: end + out), control: CGPoint(x: edge, y: end))
            p.closeSubpath()
        }
        return p
    }
}
