import DrIslandCore
import SwiftUI

/// One whole split into its status groups, each block as wide as its share, the amount in its tooltip.
struct FlowSegmentBar: View {
    let groups: [FlowGroup]
    let height: CGFloat
    @Environment(\.islandPalette) private var palette

    var body: some View {
        let shown = groups.filter { $0.amount > 0 }
        let total = max(shown.map(\.amount).reduce(0, +), 1)
        GeometryReader { geo in
            let room = geo.size.width - 2 * CGFloat(max(shown.count - 1, 0))
            HStack(spacing: 2) {
                ForEach(shown) { group in
                    let width = max(room * group.amount / total, 6)
                    RoundedRectangle(cornerRadius: 2.5, style: .continuous).fill(group.color(palette))
                        .frame(width: width)
                        .islandTip(tip(group))
                }
            }
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel(shown.map { "\($0.name) \(SprintNumber.format($0.amount))" }.joined(separator: ", "))
    }

    private func tip(_ group: FlowGroup) -> String {
        let base = "\(group.name): \(SprintNumber.format(group.amount))"
        return group.days.map { base + " · ~\(SprintNumber.format($0)) d em média" } ?? base
    }
}
