import DrIslandCore
import Foundation
import Observation

/// What the bugs and velocity charts need beyond the selected sprint: the board's bugs and the closed sprints of the board.
/// Closed sprints never change, so they are read once and kept on disk. Jira is read-only.
@MainActor
@Observable
final class ManagementSideData {
    enum Phase: Equatable {
        case idle, loading, ok, error(String)
    }

    private(set) var bugs: BugResult?
    private(set) var bugsPhase: Phase = .idle
    /// Open bugs created more than 14 and 30 days ago; nil until read.
    struct BugAging: Equatable {
        let over14: Int
        let over30: Int
    }
    private(set) var bugAging: BugAging?
    private(set) var velocitySnapshots: [SprintSnapshot] = []
    private(set) var velocityPhase: Phase = .idle

    /// The bugs around one sprint, for its closing report; `records` is nil when they could not be read.
    struct SprintBugs: Equatable {
        let sprintID: Int
        let records: [BugRecord]?
        let readAt: Date
    }
    private(set) var sprintBugs: SprintBugs?
    @ObservationIgnored private var sprintBugsTask: Task<Void, Never>?

    @ObservationIgnored private let client = JiraClient()
    @ObservationIgnored private let cache: SprintMetricsCache
    /// Closed sprints read at the same time (each also reads a few changelogs at once inside).
    private static let sprintConcurrency = 2

    init(cache: SprintMetricsCache = NoSprintMetricsCache()) {
        self.cache = cache
    }
    @ObservationIgnored private var closedSnapshots: [Int: SprintSnapshot] = [:]
    @ObservationIgnored private var bugsGeneration = 0
    @ObservationIgnored private var velocityGeneration = 0
    @ObservationIgnored private var bugsBoard: Int?
    @ObservationIgnored private var bugsTask: Task<Void, Never>?
    @ObservationIgnored private var velocityTask: Task<Void, Never>?
    @ObservationIgnored private var bugsReadAt: Date?
    /// Moving between sprints of one board reuses its bugs for this long instead of reading them again.
    private static let bugsFreshFor: TimeInterval = 300

    /// `DR_ISLAND_FAKE_MANAGEMENT`: made-up bugs and sprints instead of Jira.
    func loadDemo() {
        bugs = ManagementDemo.bugs()
        bugsPhase = .ok
        bugAging = BugAging(over14: 9, over30: 4)
        velocitySnapshots = ManagementDemo.closedSnapshots()
        velocityPhase = .ok
        sprintBugs = ManagementDemo.sprintBugs()
    }

    /// Planned against finished for the closed sprints read so far.
    func velocity(unit: MetricUnit) -> VelocityResult {
        VelocityMetrics.compute(velocitySnapshots, unit: unit, now: Date(), calendar: .current)
    }

    /// Every bug opened or resolved since the sprint started. Kept a few minutes; an older sprint than a year, or more
    /// bugs than one read brings, cannot be counted and comes back as unread.
    func loadSprintBugs(config: JiraConfig, boardID: Int, sprint: SprintRecord) {
        sprintBugsTask?.cancel()  // a read for another sprint must not replace what is kept
        if let kept = sprintBugs, kept.sprintID == sprint.id, kept.records != nil,
            Date().timeIntervalSince(kept.readAt) < Self.bugsFreshFor
        {
            return
        }
        let weeks = sprint.start.map { Int(Date().timeIntervalSince($0) / (7 * 86_400)) + 1 }
        guard let weeks, weeks <= 52 else {
            sprintBugs = SprintBugs(sprintID: sprint.id, records: nil, readAt: Date())
            return
        }
        sprintBugsTask = Task { [weak self] in
            guard let self else { return }
            var records: [BugRecord]?
            do {
                let read = try await client.fetchBugs(config, boardID: boardID, weeks: max(weeks, 1))
                records = read.recent.count < 500 ? read.recent : nil
            } catch {
                if Task.isCancelled { return }
                ErrorLog.record("Jira", "Gestão (bugs da sprint): \(error)")
            }
            guard !Task.isCancelled else { return }
            sprintBugs = SprintBugs(sprintID: sprint.id, records: records, readAt: Date())
        }
    }

    /// Stops the reads in flight (another board was chosen): their results would be dropped anyway.
    func cancelAll() {
        bugsGeneration += 1
        velocityGeneration += 1
        bugsTask?.cancel()
        velocityTask?.cancel()
        sprintBugsTask?.cancel()
        if bugsPhase == .loading { bugsPhase = .idle }
        if velocityPhase == .loading { velocityPhase = .idle }
    }

    /// Another board was chosen: nothing of the previous one may stay on screen.
    func clear() {
        bugs = nil
        bugAging = nil
        bugsBoard = nil
        velocitySnapshots = []
        sprintBugs = nil
    }

    /// The bugs of `boardID` only (its filter is the stream), not of the whole Jira project the board lives in.
    func loadBugs(config: JiraConfig, boardID: Int?) {
        guard let boardID else { bugs = nil; bugsPhase = .idle; bugsBoard = nil; return }
        if boardID == bugsBoard, bugsPhase == .ok, let readAt = bugsReadAt, Date().timeIntervalSince(readAt) < Self.bugsFreshFor { return }
        if boardID != bugsBoard { bugs = nil; bugAging = nil }  // another stream's bugs must not stay under this one's name
        bugsBoard = boardID
        bugsGeneration += 1
        let mine = bugsGeneration
        bugsPhase = .loading
        bugsTask?.cancel()
        bugsTask = Task { [weak self] in
            guard let self else { return }
            do {
                let read = try await client.fetchBugs(config, boardID: boardID)
                guard mine == bugsGeneration else { return }
                bugs = BugFlow.compute(read.recent, openNow: read.openCount, now: Date(), calendar: .current)
                bugsPhase = .ok
                bugsReadAt = Date()
                // Its own failure must not take the chart down with it.
                do {
                    async let older14 = client.fetchOpenBugCount(config, boardID: boardID, olderThanDays: 14)
                    async let older30 = client.fetchOpenBugCount(config, boardID: boardID, olderThanDays: 30)
                    let aging = try await BugAging(over14: older14, over30: older30)
                    if mine == bugsGeneration { bugAging = aging }
                } catch {
                    if mine == bugsGeneration { ErrorLog.record("Jira", "Gestão (bugs antigos): \(error)") }
                }
            } catch {
                guard mine == bugsGeneration else { return }
                ErrorLog.record("Jira", "Gestão (bugs): \(error)")
                bugsPhase = .error("Não foi possível ler os bugs.")
            }
        }
    }

    func loadVelocity(
        config: JiraConfig, sprints: [SprintRecord], sprintField: String?, points: (id: String, name: String)?,
        statuses: (categories: [String: String], names: [String: String])? = nil, fetchMissing: Bool = true
    ) {
        velocityGeneration += 1
        velocityTask?.cancel()
        let mine = velocityGeneration
        let closed = Array(sprints.filter { $0.state == "closed" }.prefix(VelocityMetrics.defaultSprints))
        // What earlier openings left on disk shows at once.
        for sprint in closed where closedSnapshots[sprint.id] == nil {
            if let saved = cache.load(sprintID: sprint.id) { closedSnapshots[sprint.id] = saved }
        }
        velocitySnapshots = closed.compactMap { closedSnapshots[$0.id] }
        guard let sprintField, !closed.isEmpty else { velocityPhase = closed.isEmpty ? .ok : .idle; return }
        let missing = closed.filter { closedSnapshots[$0.id] == nil }
        velocityPhase = missing.isEmpty ? .ok : .loading
        guard !missing.isEmpty, fetchMissing else { return }
        let client = self.client
        velocityTask = Task { [weak self] in
            do {
                try await withThrowingTaskGroup(of: SprintSnapshot.self) { group in
                    var pending = missing[...]
                    func addNext() {
                        guard let sprint = pending.popFirst() else { return }
                        group.addTask {
                            try await client.fetchSprintSnapshot(
                                config, sprint: sprint, sprintField: sprintField, points: points, statuses: statuses)
                        }
                    }
                    for _ in 0..<Self.sprintConcurrency { addNext() }
                    while let snapshot = try await group.next() {
                        guard let self, mine == self.velocityGeneration else { group.cancelAll(); return }
                        self.closedSnapshots[snapshot.sprint.id] = snapshot
                        self.cache.save(snapshot)
                        self.velocitySnapshots = closed.compactMap { self.closedSnapshots[$0.id] }  // the chart fills in as they arrive
                        addNext()
                    }
                }
                guard let self, mine == self.velocityGeneration else { return }
                self.velocityPhase = .ok
            } catch {
                guard let self, mine == self.velocityGeneration else { return }
                ErrorLog.record("Jira", "Gestão (velocity): \(error)")
                self.velocityPhase = .error("Não foi possível ler as sprints anteriores.")
            }
        }
    }
}
