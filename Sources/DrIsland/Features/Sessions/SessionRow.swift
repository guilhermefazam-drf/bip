import DrIslandCore
import SwiftUI

/// One session: where it runs, its name, what it is doing and for how long. Short of room, the name is what gives way.
/// A click goes to the app it runs in, or copies the command that opens it.
struct SessionRow: View {
    let entry: SessionEntry
    let now: Date
    let open: () -> SessionOpener.Outcome
    /// What the click did, for a moment, in place of the names.
    @State private var notice: String?
    @State private var noticeEnd: Task<Void, Never>?
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    private var session: AgentSession { entry.session }

    var body: some View {
        Button(action: click) { row }
            .buttonStyle(.islandPress)
            .pointingHandCursor()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(SessionText.spoken(entry, now: now))
            .accessibilityHint(SessionText.action(session))
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, click)
            .islandTip(tip, reads: .nothing)
    }

    private var row: some View {
        HStack(spacing: 6) {
            // A shape for each state, so it does not depend on the colour alone.
            Image(systemName: symbol)
                .font(.system(size: metrics.type(9), weight: .bold))
                .foregroundStyle(Color(color))
                .frame(width: metrics.type(12))
            if let notice {
                Text(notice)
                    .font(.system(size: CGFloat(metrics.bodySize), weight: .medium))
                    .foregroundStyle(Color(palette.text))
                    .lineLimit(1).truncationMode(.tail)
                    .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            } else {
                names
            }
            Text(status)
                .font(.system(size: CGFloat(metrics.metaSize)).monospacedDigit())
                .foregroundStyle(Color(session.state == .working || session.state == .done ? palette.textSecondary : color))
                .fixedSize()
        }
        .modifier(ListRowFrame(tint: tint, mark: session.state == .waiting ? Color(palette.amber) : nil))
    }

    @ViewBuilder private var names: some View {
        Text(session.project)
            .font(.system(size: CGFloat(metrics.bodySize), weight: .medium))
            .foregroundStyle(Color(session.state == .done ? palette.textSecondary : palette.text))
            .lineLimit(1).truncationMode(.middle)
            .layoutPriority(1)
        Text(session.name ?? "")
            .font(.system(size: CGFloat(metrics.bodySize)))
            .foregroundStyle(Color(palette.textSecondary))
            .lineLimit(1).truncationMode(.tail)
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
    }

    private func click() {
        switch open() {
        case .opened: return
        case .copied: notice = "Copiado"
        case .notFound: notice = "Não encontrei a app desta sessão"
        }
        if let notice { AccessibilityNotification.Announcement(notice).post() }
        noticeEnd?.cancel()
        noticeEnd = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { notice = nil }
        }
    }

    private var status: String {
        [SessionText.state(session.state), SessionText.time(since: entry.since, now: now)].compactMap { $0 }.joined(separator: " · ")
    }

    /// The whole name, which the row may cut, what it waits for and what a click does.
    private var tip: String {
        [session.name ?? session.project, session.reason.map(SessionText.reason)].compactMap { $0 }.joined(separator: " · ")
            + "\n" + SessionText.action(session)
    }

    private var symbol: String {
        switch session.state {
        case .waiting: "hand.raised.fill"
        case .failed: "xmark"
        case .working: "circle.lefthalf.filled"
        case .done: "checkmark"
        }
    }

    private var color: ThemeColor {
        switch session.state {
        case .waiting: palette.amber
        case .failed: palette.red
        case .working: palette.accent
        case .done: palette.textTertiary
        }
    }

    private var tint: Color? { session.state == .waiting ? Color(palette.amber).opacity(0.12) : nil }
}
