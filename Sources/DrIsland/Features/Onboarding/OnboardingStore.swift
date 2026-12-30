import DrIslandCore
import Foundation
import Observation

/// The assistant's state: the step it is on, what each connection says and the backup found in the user's gist.
/// Every choice is saved as it is made, in the same preferences the settings window writes.
@MainActor
@Observable
final class OnboardingStore {
    /// Before the steps, on a first run: the account may already hold a setup.
    enum Recovery: Equatable {
        case none, looking
        case found(GistSyncClient.Existing)
        case restoring(GistSyncClient.Existing)
        case failed(GistSyncClient.Existing, String)
        /// Brought in; the Jira token never travels, so it may still be missing.
        case restored(needsJiraToken: Bool)
    }

    var step = OnboardingStep.welcome {
        didSet { help = nil }
    }
    /// The guide being read, in place of the step.
    var help: Requirement.Service?
    private(set) var recovery = Recovery.none
    private(set) var requirements = Requirement.Service.allCases.map { Requirement($0, .checking) }
    /// The person kept none of a backup that exists: choosing the gist later replaces it.
    private(set) var declinedBackup = false
    /// Closes the window.
    var finish: () -> Void = {}

    /// Off in a test copy: the assistant neither reads nor offers the gist.
    static let usesGist = !TestCopy.isOn

    private let sync: HistorySyncStore
    private var defaults: UserDefaults { .standard }
    private static let searchLimit: Duration = .seconds(10)

    init(sync: HistorySyncStore, firstRun: Bool) {
        self.sync = sync
        if DemoData.isOn {
            // Made-up states only: no network, no Keychain.
            requirements = [Requirement(.github, .ready), Requirement(.claude, .ready), Requirement(.jira, .signedOut)]
            return
        }
        let looksForBackup = firstRun && Self.usesGist
        if looksForBackup { recovery = .looking }
        Task { await check() }
        if looksForBackup { Task { await lookForBackup() } }
    }

    func requirement(_ service: Requirement.Service) -> Requirement {
        requirements.first { $0.service == service } ?? Requirement(service, .checking)
    }

    var jiraTokenMissing: Bool {
        defaults.bool(forKey: SettingsKey.jiraEnabled) && !SecretStore.exists(account: Settings.jiraTokenAccount)
    }

    // MARK: Connections

    func check() async {
        for service in Requirement.Service.allCases { set(service, .checking) }
        async let github = Self.gitHubState(ghPath: defaults.string(forKey: SettingsKey.githubGhPath))
        async let claude = Self.claudeState()
        async let jira = jiraState()
        set(.github, await github)
        set(.claude, await claude)
        set(.jira, await jira)
    }

    private func set(_ service: Requirement.Service, _ state: Requirement.State) {
        requirements = requirements.map { $0.service == service ? Requirement(service, state) : $0 }
    }

    private nonisolated static func gitHubState(ghPath: String?) async -> Requirement.State {
        await Task.detached {
            do {
                try GitHubClient.checkAccess(ghPath: ghPath, gists: usesGist)
                return Requirement.State.ready
            } catch {
                return (error as? GitHubError).map(Requirement.github) ?? .failed("\(error.localizedDescription)")
            }
        }.value
    }

    private nonisolated static func claudeState() async -> Requirement.State {
        do {
            _ = try await UsageClient().fetch()
            return .ready
        } catch let error as UsageError {
            return Requirement.claude(error, installed: SessionsClient.locate() != nil)
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    private func jiraState() async -> Requirement.State {
        let account = Settings.jiraTokenAccount
        let token = await Task.detached { SecretStore.read(account: account) ?? "" }.value
        do {
            _ = try await JiraClient().myself(Settings.jiraConfig(token: token))
            return .ready
        } catch let error as JiraError {
            return Requirement.jira(error)
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    // MARK: Recovery

    /// A read of the account; a slow or missing `gh` just leads to the first step.
    private func lookForBackup() async {
        let ghPath = defaults.string(forKey: SettingsKey.githubGhPath)
        let found = await withTaskGroup(of: GistSyncClient.Existing?.self) { group in
            group.addTask {
                await withCheckedContinuation { continuation in
                    Thread.detachNewThread {
                        continuation.resume(returning: (try? GistSyncClient(ghPath: ghPath)?.existingSettings()) ?? nil)
                    }
                }
            }
            group.addTask {
                try? await Task.sleep(for: Self.searchLimit)
                return nil
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first
        }
        guard recovery == .looking else { return }
        recovery = found.map(Recovery.found) ?? .none
    }

    /// «Usar a minha configuração»: this Mac has never synced, so the sync adopts what the gist holds.
    func restore(_ existing: GistSyncClient.Existing) async {
        recovery = .restoring(existing)
        defaults.set(existing.gistID, forKey: SettingsKey.historyGistID)
        defaults.set(existing.login, forKey: SettingsKey.historyGistLogin)
        defaults.set(false, forKey: SettingsKey.settingsSyncedOnce)
        defaults.set(true, forKey: SettingsKey.settingsSyncEnabled)
        defaults.set(HistorySyncMode.gist.rawValue, forKey: SettingsKey.historySyncMode)
        if let problem = await sync.restore() {
            defaults.set(HistorySyncMode.local.rawValue, forKey: SettingsKey.historySyncMode)
            recovery = .failed(existing, problem)
            return
        }
        let missing = jiraTokenMissing
        recovery = .restored(needsJiraToken: missing)
        if !missing { finish() }
    }

    func startFresh() {
        if recovery != .none, recovery != .looking { declinedBackup = true }
        recovery = .none
    }

    // MARK: Storage

    func choose(_ mode: HistorySyncMode) {
        if mode == .gist, declinedBackup {
            // The new choices win over the old copy, instead of this Mac adopting it on its first sync.
            defaults.set(true, forKey: SettingsKey.settingsSyncedOnce)
            defaults.set(Date().timeIntervalSince1970, forKey: SettingsKey.settingsChangedAt)
        }
        defaults.set(mode.rawValue, forKey: SettingsKey.historySyncMode)
        sync.syncNow()
    }
}
