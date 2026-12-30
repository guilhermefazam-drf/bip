import DrIslandCore
import Foundation
import Observation

/// The Claude Code sessions of this Mac and what each one is doing. Read while the card is on, also with the island
/// closed (`SessionsPolling`), and only kept in memory: their names may say what the user is working on.
@MainActor
@Observable
final class SessionsStore {
    enum Status: Equatable {
        case loading, ready, notInstalled, unsupported
        /// The last reading did not work: the list shown is the one before.
        case failed
    }

    private(set) var status: Status = .loading
    private(set) var sessions = SessionTracker()
    /// When the list was last read; nil before the first time.
    @ObservationIgnored private(set) var readAt: Date?

    /// Sessions that now wait for the user, or that ended a long piece of work.
    @ObservationIgnored var onAlert: (([PRChange]) -> Void)?

    /// The islands (one per screen) that are open right now.
    @ObservationIgnored private var openIslands: Set<ObjectIdentifier> = []
    @ObservationIgnored private var loop: Task<Void, Never>?
    @ObservationIgnored private var lastRead: ContinuousClock.Instant?
    @ObservationIgnored private var isReading = false
    /// Changes when the card is switched off, so an answer still on its way is thrown away.
    @ObservationIgnored private var epoch = 0
    @ObservationIgnored private var failures = 0
    /// Already in the error log: each kind of failure is written once.
    @ObservationIgnored private var logged: Set<SessionsError> = []
    /// The Mac was locked, asleep or with its screens off since the last reading.
    @ObservationIgnored private var wasAway = false

    /// Failures in a row before the list gives way to what is wrong: `claude` is missing for a moment while it updates.
    private static let patience = 3

    func start() {
        ActivityGate.shared.onResume { [weak self] in self?.wasAway = true }
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.followSettings() }
        }
        followSettings()
    }

    private func followSettings() {
        guard !ProfileStore.isApplying else { return }  // half a profile: the write after the last one comes here too
        let isNeeded = Settings.readsSessions
        guard isNeeded != (loop != nil) else { return }
        if isNeeded { startLoop() } else { stop() }
    }

    /// Whether an alert that says so, held for a while, is still true.
    func isWaiting(_ id: AgentSession.ID) -> Bool { sessions.isWaiting(id) }

    /// Called by each island as it opens and closes.
    func setIslandOpen(_ open: Bool, id: ObjectIdentifier) {
        let wasOpen = !openIslands.isEmpty
        if open { openIslands.insert(id) } else { openIslands.remove(id) }
        guard loop != nil, wasOpen == openIslands.isEmpty else { return }
        // Someone is looking: no waiting for the next try.
        if open, failures > 0 { lastRead = nil }
        startLoop()
    }

    // MARK: Reading

    private func startLoop() {
        loop?.cancel()
        loop = Task { [weak self] in
            while !Task.isCancelled {
                guard let wait = self?.untilNextReading else { return }
                await ActivityGate.shared.sleep(for: wait)
                guard !Task.isCancelled else { return }
                await self?.read()
            }
        }
    }

    private func stop() {
        loop?.cancel()
        loop = nil
        epoch += 1
        lastRead = nil
        failures = 0
        sessions = SessionTracker()
        status = .loading
    }

    private var untilNextReading: TimeInterval {
        guard let lastRead else { return 0 }
        let interval = SessionsPolling.interval(islandOpen: !openIslands.isEmpty, failures: failures)
        return max(interval - (ContinuousClock.now - lastRead) / .seconds(1), 0)
    }

    private func read() async {
        lastRead = .now
        guard !isReading else { return }
        isReading = true
        defer { isReading = false }
        let epoch = epoch
        do {
            guard let executable = SessionsClient.locate() else { throw SessionsError.notInstalled }
            let found = try await SessionsClient(executable: executable).list()
            guard epoch == self.epoch else { return }
            failures = 0
            readAt = .now
            var next = sessions
            let news = next.read(found, at: .now, afterPause: wasAway)
            wasAway = false
            // Only what changed is stored: every write redraws the island.
            if sessions != next { sessions = next }
            show(.ready)
            if !news.isEmpty { onAlert?(news.compactMap(PRChange.init(session:))) }
        } catch {
            guard epoch == self.epoch else { return }
            failed(error as? SessionsError ?? .failed(code: -1))
        }
    }

    private func failed(_ error: SessionsError) {
        failures += 1
        if error != .notInstalled, logged.insert(error).inserted { ErrorLog.record("Sessões", error.message) }
        guard !sessions.hasRead || failures >= Self.patience else { return show(.failed) }
        switch error {
        case .notInstalled, .unsupported:
            if sessions.hasRead { sessions = SessionTracker() }
            show(error == .notInstalled ? .notInstalled : .unsupported)
        case .timedOut, .failed: show(.failed)
        }
    }

    private func show(_ status: Status) {
        if self.status != status { self.status = status }
    }

    // MARK: Demo

    /// Made-up sessions; the real ones are not read.
    func loadDemo() {
        switch DemoData.sessionsMode {
        case .real: start()
        case .missing: status = .notInstalled
        case .old: status = .unsupported
        case .standard, .busy, .empty, .failed:
            for reading in DemoData.sessionReadings { _ = sessions.read(reading.sessions, at: reading.at) }
            status = DemoData.sessionsMode == .failed ? .failed : .ready
        }
    }
}
