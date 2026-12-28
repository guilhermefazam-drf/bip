import DrIslandCore
import SwiftUI

/// One row of a PR or task list, all in one line: an icon, the monospaced key, short marks about it, the title, then tags
/// and the owner at the right end. The key matters more than the title, so it is the brighter of the two and the title
/// gets the room the rest leaves. `tint` paints the row (an unseen change, a review that needs you).
struct ListRow<Leading: View, AfterKey: View, Trailing: View>: View {
    let key: String?
    let title: String
    /// Between the key, what follows it and the title.
    var keySpacing: CGFloat = 6
    /// The room a `ViewThatFits` around the row counts for the title, which otherwise asks for all of its text and never
    /// fits. The title still takes what is left, and gives this room up too before a label is cut.
    var titleIdealWidth: CGFloat?
    var tint: Color?
    /// A small dot before the row (the calm look's emphasis); in the calm look it replaces `tint`.
    var mark: Color?
    @ViewBuilder var leading: Leading
    @ViewBuilder var afterKey: AfterKey
    @ViewBuilder var trailing: Trailing
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    @Environment(\.listKeyCharacters) private var keyCharacters

    var body: some View {
        HStack(spacing: palette.quietChrome ? 6 : 8) {
            leading
            HStack(spacing: keySpacing) {
                if let key { keyText(key) }
                afterKey
                if let titleIdealWidth {
                    ViewThatFits(in: .horizontal) {
                        titleText.frame(idealWidth: metrics.type(18), maxWidth: .infinity, alignment: .leading)
                        Color.clear.frame(height: 1)  // no room for a letter and the dots: nothing, not half a letter
                    }
                    .frame(minWidth: 0, idealWidth: titleIdealWidth, maxWidth: .infinity, alignment: .leading)
                } else {
                    titleText
                }
            }
            Spacer(minLength: 4)
            trailing
        }
        .modifier(ListRowFrame(tint: tint, mark: mark))
    }

    private var titleText: some View {
        Text(title)
            .font(.system(size: CGFloat(metrics.bodySize)))
            .foregroundStyle(Color(palette.textSecondary))
            .lineLimit(1).truncationMode(.tail)
    }

    private func keyText(_ key: String) -> some View {
        Text(key)
            .font(.system(size: CGFloat(metrics.metaSize), weight: .semibold, design: .monospaced))
            .foregroundStyle(Color(palette.text))
            .lineLimit(1)
            .fixedSize()
            // One width for every key in the card, so the titles start in the same column.
            .frame(
                width: keyCharacters.map { max(CGFloat(ListKeyColumn.width(characters: $0, size: metrics.metaSize)), 1) },
                alignment: .leading)
    }
}
