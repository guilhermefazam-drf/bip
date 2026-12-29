import DrIslandCore
import SwiftUI

/// The «Sessões» card: what each Claude Code session of this Mac is doing, the ones that wait for the user first.
struct SessionsBlock: View {
    let store: SessionsStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandContentHidden) private var contentHidden

    private static let installURL = URL(string: "https://code.claude.com/docs/en/quickstart")!

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CardHeader(title: "Sessões", icon: IslandBlock.sessions.icon, source: .sessions) { summary }
            if let note = Self.note(store) { ListNote(text: note.text, action: note.action) }
            TimelineView(.animation(minimumInterval: 15, paused: contentHidden)) { context in
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(store.sessions.entries.enumerated()), id: \.element.id) { position, entry in
                        SessionRow(entry: entry, now: context.date) { SessionOpener.open(entry.session, readAt: store.readAt) }
                            .rowMotion(position, of: store.sessions.entries.count)
                    }
                }
                .animation(RowMotion.list(reduceMotion: reduceMotion), value: store.sessions.entries.map(\.id))
            }
            .opacity(isStale ? 0.5 : 1)
            if let more = SessionText.hidden(store.sessions.hiddenCount) { ListNote(text: more) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .blockCard()
    }

    /// The list is the one of an earlier reading.
    private var isStale: Bool { store.status == .failed }

    @ViewBuilder private var summary: some View {
        if isStale, store.sessions.hasRead {
            Text("sem resposta").islandTip("A última leitura falhou: a lista pode estar desatualizada.", reads: .hint)
        } else if let text = SessionText.summary(waiting: store.sessions.waitingCount, working: store.sessions.workingCount) {
            Text(text).monospacedDigit().foregroundStyle(Color(store.sessions.waitingCount > 0 ? palette.amber : palette.textSecondary))
        }
    }

    /// The row that says why there is no list.
    private static func note(_ store: SessionsStore) -> (text: String, action: NoteAction?)? {
        switch store.status {
        case .loading: ("A carregar…", nil)
        case .notInstalled: ("Instala o Claude Code para veres as sessões", .link(installURL))
        case .unsupported: ("Atualiza o Claude Code · claude update", .copy("claude update"))
        case .failed: store.sessions.hasRead ? nil : ("O Claude Code não respondeu", nil)
        case .ready: store.sessions.entries.isEmpty ? ("Sem sessões abertas", nil) : nil
        }
    }

    static func contentHeight(_ store: SessionsStore, metrics m: IslandMetrics) -> CGFloat {
        let rows = store.sessions.entries.count + (note(store) == nil ? 0 : 1) + (store.sessions.hiddenCount > 0 ? 1 : 0)
        return CGFloat(m.cardHeader) + CGFloat(rows) * CGFloat(m.rowHeight)
    }
}
