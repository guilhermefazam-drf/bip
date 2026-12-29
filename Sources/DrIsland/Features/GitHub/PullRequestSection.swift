import DrIslandCore
import SwiftUI

/// The Git card's list («Os meus PRs» or «A rever»), its groups one under the other with a rule between them.
struct PullRequestSection: View {
    let content: PRListContent
    /// Unseen changes to tag rows with (empty with row alerts off).
    let changes: [PRChange]
    /// "+N mais" / "mostrar menos" of a group.
    let showAll: (PullRequestGroup.Kind, Bool) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(content.notes) { row($0) { _ in } }
            ForEach(Array(content.groups.enumerated()), id: \.element.id) { index, group in
                if index > 0 { ListRule() }
                ListSectionHeader(title: group.title)
                ForEach(Array(group.rows.enumerated()), id: \.element.id) { position, item in
                    row(item) { all in withAnimation(RowMotion.list(reduceMotion: reduceMotion)) { showAll(group.kind, all) } }
                        .rowMotion(position, of: group.rows.count)
                }
            }
            if content.unlisted > 0 { ListNote(text: "+\(content.unlisted) não listados", small: true) }
        }
        .animation(RowMotion.list(reduceMotion: reduceMotion), value: content.groups.flatMap { $0.rows.map(\.id) })
    }

    @ViewBuilder private func row(_ row: PRRow, showAll: @escaping (Bool) -> Void) -> some View {
        switch row {
        case .pr(let pr): PullRequestRow(pr: pr, change: changes.last { $0.prID == pr.id })
        case .message(let text, let action): ListNote(text: text, action: action)
        case .more(let count): ListExpander(title: "+\(count) mais") { showAll(true) }
        case .less: ListExpander(title: "mostrar menos") { showAll(false) }
        }
    }
}
