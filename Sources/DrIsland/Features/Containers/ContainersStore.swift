import AppKit
import DrIslandCore
import Observation

/// The Docker containers of this Mac, by Compose project, and what is being done to them. Each reading starts a process,
/// so they are read only while an island is open with the card in sight (`ContainersPolling`).
@MainActor
@Observable
final class ContainersStore {
    enum Status: Equatable {
        case loading, ready, notInstalled
        case stopped(ContainerRuntime)
        case failed(String)
    }

    private(set) var status: Status = .loading
    private(set) var projects: [ContainerProject] = []
    /// Actions still running.
    private(set) var pending: [ContainerTarget: ContainerAction] = [:]
    /// What went wrong with the last action on each row, until it is dismissed or tried again.
    private(set) var errors: [ContainerTarget: String] = [:]
    /// The app behind `docker`, for the shortcut that opens it.
    private(set) var runtime: ContainerRuntime = .unknown
    /// The app was asked to open and does not answer yet.
    private(set) var isOpening = false

    var runningCount: Int { projects.reduce(0) { $0 + $1.running } }

    /// The islands (one per screen) that are open right now.
    @ObservationIgnored private var openIslands: Set<ObjectIdentifier> = []
    @ObservationIgnored private var loop: Task<Void, Never>?
    @ObservationIgnored private var openingTimeout: Task<Void, Never>?
    @ObservationIgnored private var isReading = false
    /// Something changed while a reading was running: its answer may already be old.
    @ObservationIgnored private var readAgain = false
    @ObservationIgnored private var failures = 0
    /// The failure already in the error log, so one that lasts is written once.
    @ObservationIgnored private var loggedFailure: String?
    @ObservationIgnored private var isDemo = false

    /// How long the card says «A abrir…» before it goes back to offering the button.
    private static let openingLimit: TimeInterval = 90

    // MARK: Reading

    /// Called by each island as it opens and closes.
    func setIslandOpen(_ open: Bool, id: ObjectIdentifier) {
        if open { openIslands.insert(id) } else { openIslands.remove(id) }
        if openIslands.isEmpty {
            loop?.cancel()
            loop = nil
        } else if loop == nil {
            failures = 0
            startLoop()
        }
    }

    private func startLoop() {
        guard !isDemo else { return }
        loop?.cancel()
        loop = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                if Settings.showsContainers { await self.read() }
                guard !Task.isCancelled else { return }
                await ActivityGate.shared.sleep(for: ContainersPolling.interval(failures: self.failures, opening: self.isOpening))
            }
        }
    }

    private func read() async {
        guard !isReading else {
            readAgain = true
            return
        }
        isReading = true
        repeat {
            readAgain = false
            await readOnce()
        } while readAgain
        isReading = false
    }

    private func readOnce() async {
        let choice = Settings.containerRuntime
        guard let executable = ContainersClient.locate() else {
            show(.notInstalled, runtime: choice.runtime ?? .unknown)
            return
        }
        let client = ContainersClient(executable: executable, choice: choice)
        do {
            let found = ContainerProject.group(try await client.list())
            failures = 0
            loggedFailure = nil
            endOpening()
            // Only what changed is stored: every write redraws the island.
            if projects != found { projects = found }
            set(\.runtime, client.runtime())
            set(\.status, .ready)
            forgetMissing()
        } catch ContainersError.notInstalled {
            show(.notInstalled, runtime: choice.runtime ?? .unknown)
        } catch ContainersError.runtimeStopped(let stopped) {
            show(.stopped(stopped), runtime: stopped)
        } catch {
            failures += 1
            let message = (error as? ContainersError)?.message ?? error.localizedDescription
            // The last list stays: one slow answer does not mean the containers are gone.
            set(\.status, .failed(message))
            guard loggedFailure != message, !isOpening else { return }
            loggedFailure = message
            ErrorLog.record("Containers", message)
        }
    }

    /// Nothing to list, and nothing wrong either: it does not go to the error log.
    private func show(_ status: Status, runtime: ContainerRuntime) {
        failures += 1
        if !projects.isEmpty { projects = [] }
        set(\.runtime, runtime)
        set(\.status, status)
        forgetMissing()
    }

    private func set<Value: Equatable>(_ path: ReferenceWritableKeyPath<ContainersStore, Value>, _ value: Value) {
        if self[keyPath: path] != value { self[keyPath: path] = value }
    }

    /// Drops the errors of rows that no longer exist.
    private func forgetMissing() {
        guard !errors.isEmpty else { return }
        let known = Set(
            projects.flatMap { project in
                project.containers.map { ContainerTarget.container(id: $0.id) } + [project.target].compactMap { $0 }
            })
        errors = errors.filter { known.contains($0.key) }
    }

    // MARK: Actions

    func perform(_ action: ContainerAction, on target: ContainerTarget) {
        guard pending[target] == nil else { return }
        errors[target] = nil
        pending[target] = action
        Task {
            if isDemo {
                await performDemo(action, on: target)
            } else {
                await performReal(action, on: target)
            }
            pending[target] = nil
        }
    }

    private func performReal(_ action: ContainerAction, on target: ContainerTarget) async {
        do {
            guard let executable = ContainersClient.locate() else { throw ContainersError.notInstalled }
            try await ContainersClient(executable: executable, choice: Settings.containerRuntime).perform(action, on: target)
        } catch ContainersError.runtimeStopped {
            // The reading below says so for the whole card.
        } catch {
            let message = (error as? ContainersError)?.message ?? error.localizedDescription
            errors[target] = message
            ErrorLog.record("Containers", "\(action.title): \(message)")
        }
        // Before the row goes back to its buttons, so it never shows the old state in between.
        if !openIslands.isEmpty { await read() }
    }

    func dismissError(_ target: ContainerTarget) { errors[target] = nil }

    // MARK: The app

    /// Where the runtime's app is on this Mac; nil when it has none or it is not installed.
    var runtimeApp: URL? { runtime.bundleID.flatMap { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) } }

    /// Starts the runtime behind the island, or, when it already runs, brings its window to the front.
    func openRuntime() {
        guard let app = runtimeApp else { return }
        let isStarting = status != .ready
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = !isStarting
        if isStarting, !isDemo { beginOpening() }
        NSWorkspace.shared.openApplication(at: app, configuration: configuration) { [weak self] _, error in
            guard let error else { return }
            let message = error.localizedDescription
            Task { @MainActor in
                self?.endOpening()
                ErrorLog.record("Containers", "Abrir a app: \(message)")
            }
        }
    }

    private func beginOpening() {
        isOpening = true
        openingTimeout?.cancel()
        openingTimeout = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.openingLimit))
            guard !Task.isCancelled else { return }
            self?.endOpening()
        }
        if !openIslands.isEmpty { startLoop() }
    }

    private func endOpening() {
        guard isOpening else { return }
        isOpening = false
        openingTimeout?.cancel()
        openingTimeout = nil
    }

    // MARK: Demo

    /// Made-up containers; the buttons only change what the card shows.
    func loadDemo() {
        guard DemoData.containersMode != .real else { return }
        isDemo = true
        runtime = .orbStack
        guard DemoData.containersMode != .stopped else {
            status = .stopped(runtime)
            return
        }
        projects = ContainerProject.group(DemoData.containers)
        status = .ready
        if DemoData.containersMode == .busy {
            pending[.project("propostas-pdf")] = .restart
            errors[.container(id: "a3")] = "port is already allocated"
        }
    }

    private func performDemo(_ action: ContainerAction, on target: ContainerTarget) async {
        try? await Task.sleep(for: .seconds(1.2))
        let containers = projects.flatMap(\.containers).map { container in
            guard target == .container(id: container.id) || target == container.project.map(ContainerTarget.project) else {
                return container
            }
            var changed = container
            changed.state = action == .stop ? .exited : .running
            changed.exitCode = action == .stop ? 0 : nil
            return changed
        }
        projects = ContainerProject.group(containers)
    }
}
