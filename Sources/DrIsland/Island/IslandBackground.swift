import DrIslandCore
import SwiftUI

/// The expanded island's fill: Liquid Glass when it is on (macOS 26+, not with Reduce Transparency), otherwise the
/// theme's base (flat or a top-to-bottom gradient) and, when the collar differs from the base, a band of that colour
/// under the physical notch so the island still blends with it.
struct IslandBackground: View {
    let palette: IslandPalette
    /// Height of the collar band: the notch strip plus the gap above the content.
    let collarHeight: CGFloat
    let reduceTransparency: Bool
    var glass = false
    /// Painted this far past each side and below its frame, so a spring going past the open size still has a fill. The
    /// island's shape clips it.
    var bleed = CGSize.zero

    var body: some View {
        Group {
            if glass && !reduceTransparency && IslandGlass.isAvailable {
                IslandGlass(collarHeight: collarHeight)
            } else {
                solid
            }
        }
        .padding(.horizontal, -bleed.width)
        .padding(.bottom, -bleed.height)
    }

    private var solid: some View {
        ZStack(alignment: .top) {
            Color(palette.base.last ?? palette.collar)
            // The gradient keeps its proportions in the frame; below it the last colour goes on.
            if palette.base.count > 1 {
                LinearGradient(colors: palette.base.map { Color($0) }, startPoint: .top, endPoint: .bottom)
                    .padding(.bottom, bleed.height)
            }
            if palette.collar != palette.base.first {
                Color(palette.collar).frame(height: collarHeight)
            }
        }
    }
}
