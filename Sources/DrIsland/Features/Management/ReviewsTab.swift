import AppKit
import DrIslandCore
import SwiftUI

/// The sprint's PRs waiting for review, the longest wait first. Clicking one opens it on GitHub.
struct ReviewsTab: View {
    let store: ManagementStore
    let height: CGFloat
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandContentHidden) private var contentHidden
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        let snapshot = store.shownSnapshot
        let reviews = store.reviews
        let queue = reviews.sprintID == snapshot?.sprint.id ? reviews.queue : nil
        ReportCard(title: "Reviews", icon: "arrow.triangle.pull", text: nil, height: height) {
            if let error = reviews.error { Pill(error, Color(palette.red)) }
            if let queue {
                if queue.truncated { Pill("Lista incompleta: aperta o âmbito em Definições → GitHub", Color(palette.amber)) }
                if let median = queue.medianFirstReview {
                    detail("Primeira review em \(ReviewQueue.duration(median)), em mediana, nos PRs desta sprint")
                }
                ReportSection(title: "À espera de review", isEmpty: queue.waiting.isEmpty) {
                    ForEach(queue.waiting) { row($0) }
                }
            } else if snapshot == nil {
                ListNote(text: ManagementStateMessage.text(for: store))
            } else if reviews.isLoading {
                ListNote(text: "A carregar…")
            }
        }
        // Again each time the page is shown: the store keeps what it read for a few minutes.
        .task(id: "\(snapshot?.sprint.id ?? 0) \(contentHidden)") { if !contentHidden { store.loadReviews() } }
    }

    private func detail(_ text: String) -> some View {
        Text(text).font(.system(size: CGFloat(metrics.metaSize))).foregroundStyle(Color(palette.textSecondary))
    }

    private func row(_ entry: ReviewQueue.Entry) -> some View {
        let waited = ReviewQueue.duration(Date().timeIntervalSince(entry.since))
        return Button {
            NSWorkspace.shared.open(entry.pr.url)
        } label: {
            HStack(spacing: 8) {
                Text(entry.taskKey).font(.system(size: CGFloat(metrics.metaSize), weight: .medium, design: .monospaced))
                    .foregroundStyle(Color(palette.textTertiary))
                Text(entry.pr.title).font(.system(size: CGFloat(metrics.bodySize))).foregroundStyle(Color(palette.text)).lineLimit(1)
                Spacer(minLength: 4)
                Text("\(entry.pr.repository.split(separator: "/").last.map(String.init) ?? "")#\(entry.pr.number) · há \(waited)")
                    .font(.system(size: CGFloat(metrics.metaSize)).monospacedDigit())
                    .foregroundStyle(Color(palette.textSecondary)).lineLimit(1).fixedSize()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.islandPress)
        .help(entry.pr.title)
        .accessibilityLabel("\(entry.taskKey), \(entry.pr.title), à espera há \(waited)")
        .accessibilityHint("Abre o pull request no GitHub")
    }
}
