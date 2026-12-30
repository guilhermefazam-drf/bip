import DrIslandCore
import SwiftUI

/// The footer row, from three views in order: shortcuts, player, logos (`FooterPlacement`). Its ideal width is what
/// they need side by side, so `ViewThatFits` can pick a shorter version before they overlap.
struct FooterLayout: Layout {
    private static let gap = 8.0

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let needed = FooterPlacement.width(
            leading: sizes[0].width, player: sizes[1].width, trailing: sizes[2].width, gap: Self.gap)
        return CGSize(width: proposal.width ?? needed, height: sizes.map(\.height).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let playerX = FooterPlacement.playerX(
            width: bounds.width, leading: sizes[0].width, player: sizes[1].width, trailing: sizes[2].width, gap: Self.gap)
        let xs = [0, playerX, bounds.width - sizes[2].width]
        for (index, view) in subviews.enumerated() {
            view.place(
                at: CGPoint(x: bounds.minX + xs[index], y: bounds.midY), anchor: .leading,
                proposal: ProposedViewSize(sizes[index]))
        }
    }
}
