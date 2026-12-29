import DrIslandCore
import SwiftUI

/// The list the header bell opens, inside the island: the latest alerts on one line each, the read ones dimmed, and
/// «Ver histórico» at the end.
struct AlertsPopover: View {
    let entries: [AlertEntry]
    let unreadSince: Date
    let openAll: () -> Void
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    static let width: CGFloat = 380

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            VStack(alignment: .leading, spacing: 0) {
                if entries.isEmpty {
                    Text("Sem avisos").font(.system(size: CGFloat(metrics.bodySize))).foregroundStyle(Color(palette.textSecondary))
                        .padding(.vertical, 6)
                }
                ForEach(Array(entries.enumerated()), id: \.element.id) { position, entry in
                    row(entry, now: context.date)
                        .rowAppearance(shown, position, of: entries.count)
                        .rowMotion(position, of: entries.count)
                }
                Divider().padding(.vertical, 4)
                Button(action: openAll) {
                    Text("Ver histórico").font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(Color(palette.textSecondary))
                        .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                }
                .buttonStyle(.islandPress).pointingHandCursor()
            }
            .animation(RowMotion.list(reduceMotion: reduceMotion), value: entries.map(\.id))
        }
        .onAppear { shown = true }
        .padding(10)
        .frame(width: metrics.type(Self.width))
        .background {
            let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
            shape.fill(Color(palette.surfaceRaised.over(palette.base.last ?? ThemeColor(0x000000))))
                .overlay(shape.strokeBorder(Color(palette.border), lineWidth: 1))
                .shadow(color: .black.opacity(0.5), radius: 16, y: 6)
        }
    }

    /// The same row as the history (tone dot and full message), dimmed once read.
    private func row(_ entry: AlertEntry, now: Date) -> some View {
        EntryRow(entry: entry, caption: EntryRow.relative(entry.date, now: now))
            .opacity(entry.date > unreadSince ? 1 : 0.65)
    }
}
