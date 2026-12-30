import DrIslandCore
import Foundation
import Observation

/// The «Reviews» tab's data: the sprint's PRs waiting for review. Read when the tab is opened and kept for a few minutes,
/// apart from `PullRequestStore` so other people's PRs never change its counts or alerts. GitHub is read-only.
@MainActor
@Observable
final class ReviewQueueStore {
    private(set) var queue: ReviewQueue?
    /// The sprint `queue` is about.
    private(set) var sprintID: Int?
    private(set) var isLoading = false
    private(set) var error: String?
    /// The repositories of the PRs the app already sees, for when the settings have no scope.
    @ObservationIgnored var knownRepositories: () -> [String] = { [] }

    @ObservationIgnored private let client = GitHubClient()
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var readAt: Date?
    @ObservationIgnored private var readScope: String?
    /// The sprint and scope of the read in flight.
    @ObservationIgnored private var loading: String?
    private static let freshFor: TimeInterval = 300

    func load(_ snapshot: SprintSnapshot) {
        let sprint = snapshot.sprint
        if sprintID != sprint.id { queue = nil; error = nil; readAt = nil }  // another sprint's PRs must not stay
        sprintID = sprint.id
        guard Settings.githubEnabled else { return fail("O GitHub está desligado. Ver Definições → GitHub.") }
        let options = Settings.githubOptions
        guard let qualifiers = SprintPRSearch.qualifiers(scope: options.scope, knownRepositories: knownRepositories()) else {
            return fail("Indica a organização ou os repositórios em Definições → GitHub → Âmbito.")
        }
        if let readAt, readScope == qualifiers, Date().timeIntervalSince(readAt) < Self.freshFor { return }
        // A second view or a quick tab flip must not start the same searches again.
        if isLoading, loading == "\(sprint.id) \(qualifiers)" { return }
        loading = "\(sprint.id) \(qualifiers)"
        task?.cancel()
        isLoading = true
        error = nil
        let keys = Set(snapshot.issues.map(\.key))
        let start = sprint.start ?? Date(timeIntervalSinceNow: -14 * 86_400)
        task = Task { [weak self, client] in
            do {
                async let open = client.fetchSprintPRs(options, kind: .open, qualifiers: qualifiers)
                async let recent = client.fetchSprintPRs(
                    options, kind: .created(since: start, until: sprint.state == "closed" ? sprint.completedAt ?? sprint.end : nil),
                    qualifiers: qualifiers)
                let (waiting, since) = try await (open, recent)
                guard let self, !Task.isCancelled else { return }
                queue = ReviewQueue.build(
                    open: waiting.prs, recent: since.prs, sprintKeys: keys, secondReviewKeys: JiraStore.secondReviewKeys,
                    truncated: waiting.truncated || since.truncated)
                readAt = Date()
                readScope = qualifiers
                isLoading = false
            } catch {
                guard let self, !Task.isCancelled else { return }
                ErrorLog.record("GitHub", "Gestão (reviews): \(error)")
                self.fail(Self.message(error))
            }
        }
    }

    /// `DR_ISLAND_FAKE_MANAGEMENT`: a made-up queue instead of GitHub.
    func loadDemo(_ demo: ReviewQueue, sprintID: Int) {
        queue = demo
        self.sprintID = sprintID
        readAt = Date()
    }

    /// The last queue stays on screen, with the reason above it.
    private func fail(_ message: String) {
        error = message
        isLoading = false
    }

    private static func message(_ error: Error) -> String {
        switch error as? GitHubError {
        case .notInstalled: "Falta o `gh`. Ver Definições → GitHub."
        case .notAuthenticated: "O `gh` não tem sessão iniciada. Ver Definições → GitHub."
        case .failed(let text): "O GitHub respondeu: \(text)"
        default: "Não foi possível ler os PRs do GitHub."
        }
    }
}
