import SwiftUI

/// BIP's mark and name as one piece, in a single colour (the surrounding foreground style): the bubble with its
/// heartbeat cut out.
struct BipLockup: View {
    let height: CGFloat
    /// Off leaves only the bubble, where there is no room for the name.
    var showsName = true

    var body: some View {
        HStack(spacing: 2) {
            BubbleShape()
                .overlay {
                    PulseShape()
                        .stroke(style: StrokeStyle(lineWidth: height / 11, lineCap: .round, lineJoin: .round))
                        .offset(y: -height * 0.1)
                        .blendMode(.destinationOut)
                }
                .compositingGroup()
                .frame(width: height, height: height)
            if showsName { Text("BIP").font(.system(size: height * 0.7, weight: .bold)) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("BIP")
    }
}
