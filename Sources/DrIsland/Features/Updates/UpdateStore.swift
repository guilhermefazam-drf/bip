import AppKit
import DrIslandCore
import Observation

/// Looks for a new version of the app at every launch and then once a day, and says so once per version. It never downloads or installs anything.
@MainActor
@Observable
final class UpdateStore {
    /// What the last check asked for by the user came to.
    enum Outcome: Equatable {
        case upToDate
        case found(String)
        case failed(String)
    }

    let installed = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    private(set) var latestTag: String?
    private(set) var isChecking = false
    private(set) var outcome: Outcome?
    @ObservationIgnored var onAlert: (([PRChange]) -> Void)?

    @ObservationIgnored private var checkedAt: Date?
    @ObservationIgnored private var triedAt: Date?
    @ObservationIgnored private var announcedTag: String?
    @ObservationIgnored private var task: Task<Void, Never>?

    /// Development aid: `DR_ISLAND_FAKE_UPDATE=9.9.9` answers without the network and saves nothing.
    private static let fake = ProcessInfo.processInfo.environment["DR_ISLAND_FAKE_UPDATE"].flatMap(Release.init(tag:))

    /// Not in a development copy, with made-up data or while only drawing pictures.
    var canCheck: Bool {
        if Self.fake != nil { return true }
        let info = Bundle.main.infoDictionary
        return !DemoData.isOn && info?["DRTestCopy"] as? Bool != true && !installed.isEmpty && SettingsSnapshot.folder == nil
    }

    /// The newer version still to be installed.
    var pending: Release? { UpdatePolicy.pending(latest: latestTag, installed: installed) }

    init() {
        if let fake = Self.fake {
            latestTag = fake.tag  // the menu and «Acerca» show it at once
            return
        }
        let d = UserDefaults.standard
        latestTag = d.string(forKey: SettingsKey.updateLatestTag)
        announcedTag = d.string(forKey: SettingsKey.updateAnnouncedTag)
        checkedAt = d.object(forKey: SettingsKey.updateCheckedAt) as? Date
        triedAt = d.object(forKey: SettingsKey.updateTriedAt) as? Date
    }

    func start() {
        guard canCheck, task == nil else { return }
        task = Task { [weak self] in
            // After the launch splash, so the alert does not cover it.
            try? await Task.sleep(for: .seconds(Self.fake == nil ? 20 : 8))
            var atLaunch = true
            while !Task.isCancelled {
                await self?.checkIfDue(atLaunch: atLaunch)
                atLaunch = false
                await ActivityGate.shared.sleep(for: UpdatePolicy.retryInterval)
            }
        }
    }

    private func checkIfDue(atLaunch: Bool) async {
        await ActivityGate.shared.waitUntilActive()
        guard Settings.updateCheckEnabled, UpdatePolicy.isDue(now: .now, checkedAt: checkedAt, triedAt: triedAt, atLaunch: atLaunch)
        else { return }
        await check(manual: false)
    }

    /// «Verificar agora»: ignores the intervals and says how it went.
    func checkNow() {
        guard canCheck else { return }
        Task { await check(manual: true) }
    }

    private func check(manual: Bool) async {
        guard !isChecking else { return }
        isChecking = true
        defer { isChecking = false }
        outcome = nil
        triedAt = .now
        save(triedAt, SettingsKey.updateTriedAt)
        do {
            let release = if let fake = Self.fake { fake } else { try await ReleaseClient().latest() }
            checkedAt = .now
            save(checkedAt, SettingsKey.updateCheckedAt)
            if let release {
                latestTag = release.tag
                save(latestTag, SettingsKey.updateLatestTag)
            }
            if manual { outcome = pending.map { .found($0.number) } ?? .upToDate }
            announce(manual: manual)
        } catch {
            let failure = error as? UpdateError ?? .invalidResponse
            if manual {
                outcome = .failed(failure.message)
            } else if failure == .invalidResponse {
                ErrorLog.record("Atualizações", failure.message)
            }
        }
    }

    private func announce(manual: Bool) {
        guard let release = pending, UpdatePolicy.shouldAnnounce(release, announced: announcedTag) else { return }
        // Marked before it goes out, so it can never come twice.
        announcedTag = release.tag
        save(announcedTag, SettingsKey.updateAnnouncedTag)
        // Who asked is looking at the answer.
        guard !manual else { return }
        onAlert?([PRChange(prID: "app-update", ref: release.number, title: "Versão nova disponível", kind: .appUpdate)])
    }

    private func save(_ value: Any?, _ key: String) {
        guard Self.fake == nil else { return }
        UserDefaults.standard.set(value, forKey: key)
    }

    func openPage() {
        if let page = pending?.page { NSWorkspace.shared.open(page) }
    }
}
