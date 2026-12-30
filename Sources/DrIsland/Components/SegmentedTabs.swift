import DrIslandCore
import SwiftUI

/// Small tabs inside a card header ("Meus 3 | A rever 4"). A tab with unseen changes shows a dot in the change's colour.
struct SegmentedTabs: View {
    struct Tab: Identifiable {
        let id: String
        let title: String
        var count: Int?
        var badge: Color?
    }

    let tabs: [Tab]
    @Binding var selection: String
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var pill

    var body: some View {
        HStack(spacing: 2) {
            ForEach(tabs) { tab in
                let selected = tab.id == selection
                Button {
                    withAnimation(RowMotion.list(reduceMotion: reduceMotion)) { selection = tab.id }
                } label: {
                    HStack(spacing: 4) {
                        Text(tab.count.map { "\(tab.title) \($0)" } ?? tab.title).monospacedDigit()
                        if let badge = tab.badge, !selected { Circle().fill(badge).frame(width: 6, height: 6) }
                    }
                    .font(.system(size: CGFloat(metrics.metaSize), weight: selected ? .semibold : .medium))
                    .foregroundStyle(Color(selected ? palette.text : palette.textSecondary))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background {
                        if selected {
                            RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color(palette.surface))
                                .shadow(color: .black.opacity(0.25), radius: 1, y: 1)
                                // Its own identity per tab with Reduce Motion, so it does not travel between them.
                                .matchedGeometryEffect(id: reduceMotion ? tab.id : "selected", in: pill)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.islandPress)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        // Whole, whatever the header's title leaves: that one can be cut short.
        .lineLimit(1)
        .fixedSize()
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color(palette.surfaceRaised)))
    }
}
