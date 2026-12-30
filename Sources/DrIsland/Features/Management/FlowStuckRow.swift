import DrIslandCore
import SwiftUI

/// A task that is flagged or has sat in one status for a while, as a row of the island's lists: a dot, the key, the
/// status and the days.
struct FlowStuckRow: View {
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    let task: FlowStuckTask

    /// One line, so shorter than a list row with its meta line.
    static func height(_ m: IslandMetrics) -> CGFloat { m.rowHasMeta ? m.room(26) : CGFloat(m.rowHeight) }

    var body: some View {
        let tone = task.isFlagged ? Color(palette.red) : Color(palette.amber)
        HStack(spacing: 8) {
            Circle().fill(tone).frame(width: 6, height: 6).frame(width: metrics.type(14))
            Text(task.key).font(.system(size: CGFloat(metrics.metaSize), weight: .medium, design: .monospaced))
                .foregroundStyle(Color(palette.textTertiary))
            Text(task.statusName + (task.isFlagged ? " · bloqueada" : ""))
                .font(.system(size: CGFloat(metrics.bodySize))).foregroundStyle(Color(palette.text))
                .lineLimit(1).truncationMode(.tail)
            Spacer(minLength: 4)
            Text("\(Int(task.days.rounded())) d").font(.system(size: CGFloat(metrics.metaSize)).monospacedDigit())
                .foregroundStyle(Color(palette.textSecondary))
        }
        .frame(height: Self.height(metrics))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(task.key), \(task.statusName), há \(Int(task.days.rounded())) dias\(task.isFlagged ? ", bloqueada" : "")")
    }
}
