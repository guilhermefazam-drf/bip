import AppKit
import DrIslandCore
import Observation

/// The apps that weigh on this Mac, and what is being done to them. Read only while an island is open with the card in
/// sight. Whatever it pauses is written down first, and goes on when the card or the app is no longer there to resume it.
@MainActor
@Observable
final class MemoryStore {
    /// What the card lists; empty until the first reading.
    private(set) var rows: [MemoryApp] = []
    private(set) var pressure: MemoryPressure?
    /// Actions still running, by `MemoryApp.id`.
    private(set) var pending: [String: MemoryAction] = [:]
    /// What went wrong with the last action on each row, until it is dismissed or tried again.
    private(set) var errors: [String: String] = [:]
    /// The pointer is over the card: the rows keep their places.
    @ObservationIgnored var holdsRows = false

    /// Processes paused from here, the ones of each app in the order they were stopped.
    @ObservationIgnored private var paused: [ProcessIdentity] = []
    @ObservationIgnored private var previous: (samples: [ProcessSample], at: ContinuousClock.Instant)?
    @ObservationIgnored private var readings = 0
    /// The islands (one per screen) that are open right now.
    @ObservationIgnored private var openIslands: Set<ObjectIdentifier> = []
    @ObservationIgnored private var loop: Task<Void, Never>?
    @ObservationIgnored private var isDemo = false

    /// How long a closing app has to be gone; past that it is probably asking whether to save.
    private static let closingLimit = Duration.seconds(10)

    private static let stillOpen = "Ainda aberta: quer guardar?"

    /// After a crash or a forced quit, wakes what was left paused.
    func start() {
        paused = Settings.pausedProcesses
        resumeAll()
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !ProfileStore.isApplying, !self.paused.isEmpty, Settings.memoryMustResume else { return }
                self.resumeAll()
            }
        }
    }

    // MARK: Reading

    /// Called by each island as it opens and closes.
    func setIslandOpen(_ open: Bool, id: ObjectIdentifier) {
        if open { openIslands.insert(id) } else { openIslands.remove(id) }
        if openIslands.isEmpty {
            loop?.cancel()
            loop = nil
            holdsRows = false
        } else if loop == nil, !isDemo {
            readings = 0
            previous = nil
            loop = Task { [weak self] in
                while !Task.isCancelled {
                    guard let self else { return }
                    if !Settings.memoryMustResume { await self.read() }
                    guard !Task.isCancelled else { return }
                    await ActivityGate.shared.sleep(for: MemoryPolling.interval(readings: self.readings))
                }
            }
        }
    }

    private func read() async {
        let now = ContinuousClock.now
        let (samples, pressure) = await Task.detached(priority: .userInitiated) {
            let sampler = ProcessSampler()
            return (sampler.samples(), sampler.pressure())
        }.value
        let elapsed = previous.map { now - $0.at } ?? .zero
        let apps = MemoryApp.group(
            samples, previous: previous?.samples ?? [], elapsed: elapsed / .seconds(1), ownPID: ProcessInfo.processInfo.processIdentifier)
        previous = (samples, now)
        readings += 1
        forgetGone(samples)
        let ours = Set(paused)
        let pinned = Set(apps.filter { $0.isPaused && !ours.isDisjoint(with: $0.processes) }.map(\.id))
        // The first list has no CPU yet, so it may still change once.
        let found = MemoryRanking.visible(apps, pinned: pinned, holding: holdsRows && readings > 2 ? rows.map(\.id) : [])
        // Only what changed is stored: every write redraws the island.
        if rows != found { rows = found }
        if self.pressure != pressure { self.pressure = pressure }
        if !errors.isEmpty {
            let known = Set(apps.map(\.id))
            errors = errors.filter { known.contains($0.key) }
        }
    }

    // MARK: Actions

    func perform(_ action: MemoryAction, on app: MemoryApp) {
        guard pending[app.id] == nil else { return }
        errors[app.id] = nil
        pending[app.id] = action
        Task {
            if isDemo {
                await performDemo(action, on: app)
            } else {
                if let error = await performReal(action, on: app.id) {
                    errors[app.id] = error
                }
                // Before the row goes back to its buttons, so it never shows the old state in between.
                if !openIslands.isEmpty { await read() }
            }
            pending[app.id] = nil
        }
    }

    func dismissError(_ id: String) { errors[id] = nil }

    /// What went wrong, if anything.
    private func performReal(_ action: MemoryAction, on id: String) async -> String? {
        // The list may be seconds old: the app may have started more processes since.
        let samples = await Task.detached(priority: .userInitiated) { ProcessSampler().samples() }.value
        let apps = MemoryApp.group(samples, previous: [], elapsed: 0, ownPID: ProcessInfo.processInfo.processIdentifier)
        guard let app = apps.first(where: { $0.id == id }), app.protection != .all else { return nil }
        switch action {
        case .pause:
            guard app.protection == .none else { return nil }
            // Written down before they stop, so a crash right after cannot leave them so.
            remember(app.processes)
            let result = ProcessControl().send(.pause, to: app.processes)
            guard result.reached.isEmpty else { return nil }
            forget(app.processes)
            return result.refused > 0 ? "O macOS não deixou pausar" : nil
        case .resume: return resume(app.processes)
        case .close:
            // A paused app cannot answer: it has to go on before it can close.
            if app.isPaused, let error = resume(app.processes) { return error }
            return await close(app)
        }
    }

    private func resume(_ processes: [ProcessIdentity]) -> String? {
        guard ProcessControl().send(.resume, to: processes).refused == 0 else { return "O macOS não deixou retomar" }
        forget(processes)
        return nil
    }

    private func close(_ app: MemoryApp) async -> String? {
        let pids = Set(app.processes.map(\.pid))
        // By process and not by path: Safari's bundle is in one place for the Finder and in another for the kernel.
        let windows = NSWorkspace.shared.runningApplications.filter {
            app.bundlePath != nil && pids.contains($0.processIdentifier) && $0.bundleURL?.lastPathComponent == "\(app.name).app"
        }
        let isGone: () -> Bool
        if windows.isEmpty {
            let result = ProcessControl().send(.close, to: app.processes)
            if result.reached.isEmpty { return result.refused > 0 ? "O macOS não deixou fechar" : nil }
            isGone = { !result.reached.contains(where: ProcessSampler.isRunning) }
        } else {
            guard windows.allSatisfy({ $0.terminate() || $0.isTerminated }) else { return "O macOS não deixou fechar" }
            isGone = { windows.allSatisfy(\.isTerminated) }
        }
        let limit = ContinuousClock.now + Self.closingLimit
        while !isGone() {
            guard ContinuousClock.now < limit else { return windows.isEmpty ? "Não fechou" : Self.stillOpen }
            try? await Task.sleep(for: .milliseconds(200))
        }
        return nil
    }

    // MARK: Paused

    /// Wakes everything paused from here: at quit, and when there is no card to do it from.
    func resumeAll() {
        guard !paused.isEmpty else { return }
        _ = ProcessControl().send(.resume, to: paused)
        paused = []
        save()
    }

    private func remember(_ processes: [ProcessIdentity]) {
        paused += processes.filter { !paused.contains($0) }
        save()
    }

    private func forget(_ processes: [ProcessIdentity]) {
        paused.removeAll(where: processes.contains)
        save()
    }

    private func forgetGone(_ samples: [ProcessSample]) {
        guard !paused.isEmpty else { return }
        let gone = paused.filter { !Set(samples.map(\.identity)).contains($0) }
        if !gone.isEmpty { forget(gone) }
    }

    /// The demo mode shares its preferences with the real app, whose list it must not touch.
    private func save() { if !DemoData.isOn { Settings.pausedProcesses = paused } }

    // MARK: Demo

    /// Made-up apps; the buttons only change what the card shows.
    func loadDemo() {
        guard DemoData.memoryMode != .real else { return }
        isDemo = true
        rows = DemoData.memoryApps
        pressure = DemoData.memoryPressure
        if DemoData.memoryMode == .busy {
            pending[rows[1].id] = .close
            errors[rows[2].id] = Self.stillOpen
        }
    }

    private func performDemo(_ action: MemoryAction, on app: MemoryApp) async {
        try? await Task.sleep(for: .seconds(0.8))
        if action == .close { rows.removeAll { $0.id == app.id } }
        rows = rows.map { row in
            guard row.id == app.id else { return row }
            return MemoryApp(
                id: row.id, name: row.name, bundlePath: row.bundlePath, processes: row.processes, footprint: row.footprint,
                cpu: action == .pause ? 0 : 12, pausedCount: action == .pause ? row.processes.count : 0, protection: row.protection)
        }
    }
}
