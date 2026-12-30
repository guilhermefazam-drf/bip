import DrIslandCore
import SwiftUI

/// A segmented choice drawn like the island's other controls. The system's own would look inactive: the island's
/// panel never becomes the key window.
struct ChipPicker<Value: Hashable>: View {
    /// What is being chosen, for VoiceOver.
    let group: String
    let options: [(value: Value, title: String)]
    let selection: Value
    let select: (Value) -> Void
    /// SF Symbols shown instead of the titles, which VoiceOver still reads.
    var icons: [Value: String] = [:]

    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.value) { option in
                let selected = option.value == selection
                Button {
                    select(option.value)
                } label: {
                    Group {
                        if let icon = icons[option.value] { Image(systemName: icon) } else { Text(option.title) }
                    }
                    .font(.system(size: CGFloat(metrics.metaSize), weight: selected ? .semibold : .regular))
                    .foregroundStyle(Color(selected ? palette.accent : palette.textSecondary))
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .padding(.horizontal, 7)
                    .frame(minWidth: CGFloat(AppearancePanel.minimumRow), maxHeight: .infinity)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(selected ? Color(palette.accent).opacity(0.18) : .clear)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.islandPress)
                .accessibilityLabel("\(group), \(option.title)")
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .frame(height: CGFloat(AppearancePanel.rowHeight(metrics)))
        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(Color(palette.border), lineWidth: 0.5))
        .fixedSize(horizontal: true, vertical: false)
    }
}
