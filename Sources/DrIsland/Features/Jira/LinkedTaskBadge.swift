import AppKit
import DrIslandCore
import SwiftUI

private struct LinkedTasksKey: EnvironmentKey {
    static let defaultValue = LinkedTasks()
}

extension EnvironmentValues {
    /// Finds each PR's Jira task (set once by `IslandView`, as `linkedPullRequests`).
    var linkedTasks: LinkedTasks {
        get { self[LinkedTasksKey.self] }
        set { self[LinkedTasksKey.self] = newValue }
    }
}

/// The Jira task of a PR on its row: Jira's icon (the one on its card), the key and, when the task was read, its status
/// (less of it in a narrow column, see `LinkedTaskDetail`). Clicking opens the task.
struct LinkedTaskBadge: View {
    let link: LinkedTask
    var detail: LinkedTaskDetail = .full
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        Button {
            NSWorkspace.shared.open(link.url)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: IslandBlock.jira.icon)
                    .font(.system(size: CGFloat(metrics.metaSize), weight: .semibold))
                    .foregroundStyle(Color(palette.accent))
                if detail.showsKey {
                    Text(link.key)
                        .font(.system(size: CGFloat(metrics.metaSize), weight: .semibold, design: .monospaced))
                        .foregroundStyle(Color(palette.textSecondary))
                        .lineLimit(1)
                        .fixedSize()
                }
                if detail.showsStatus, let task = link.task { TaskStatusBadge(task: task) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.islandPress)
        .islandTip(link.tip)
    }
}
