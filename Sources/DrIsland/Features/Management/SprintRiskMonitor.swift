import AppKit
import DrIslandCore
import Foundation

/// Looks at the active sprints once every working day, from 09:00, and reports what puts them at risk (`SprintRisk`).
/// Apart from `ManagementStore`, so it never moves the page's selection. Jira is read-only.
@MainActor
final class SprintRiskMonitor {
    var onAlert: (([PRChange]) -> Void)?

    private static let fromHour = 9
    /// How often it looks whether today's check is due; also the wait after a failed one.
    private static let retryAfter: TimeInterval = 30 * 60
    private static let dayKey = "sprintRiskCheckedDay"
    private static let announcedKey = "sprintRiskAnnounced"

    private let client = JiraClient()
    private var loop: Task<Void, Never>?
    private var isChecking = false

    func start() {
        loop = Task { [weak self] in
            while !Task.isCancelled {
                await self?.checkIfDue()
                await ActivityGate.shared.sleep(for: Self.retryAfter)
            }
        }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) {
            [weak self] _ in
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(30))  // the network is rarely back the instant the Mac wakes
                await self?.checkIfDue()
            }
        }
    }

    private func checkIfDue(now: Date = Date()) async {
        let calendar = Calendar.current
        let today = now.formatted(.iso8601.year().month().day().dateSeparator(.dash))
        guard !isChecking, !calendar.isDateInWeekend(now), calendar.component(.hour, from: now) >= Self.fromHour,
            UserDefaults.standard.string(forKey: Self.dayKey) != today,
            Settings.jiraEnabled, ProfileStore.anyOn(SettingsKey.alertSprintRisk)
        else { return }
        isChecking = true
        defer { isChecking = false }
        do {
            guard try await check(now: now, calendar: calendar) else { return }
            UserDefaults.standard.set(today, forKey: Self.dayKey)
        } catch {
            ErrorLog.record("Jira", "Sprint em risco: \(error)")
        }
    }

    /// False when Jira is not set up yet, so the day is not spent.
    private func check(now: Date, calendar: Calendar) async throws -> Bool {
        let account = Settings.jiraTokenAccount
        let token = await Task.detached(priority: .utility) { SecretStore.read(account: account) ?? "" }.value
        let config = Settings.jiraConfig(token: token)
        guard config.isComplete else { return false }
        async let fieldsRead = client.fetchFieldIDs(config)
        async let statusesRead = client.fetchStatuses(config)
        let (fields, statuses) = try await (fieldsRead, statusesRead)
        guard let sprintField = fields.sprint else { return false }
        // The boards chosen in the settings; else those of the sprints the user has tasks in.
        var boards = Settings.jiraSprintBoards
        if boards.isEmpty {
            boards = Set(try await client.fetchActiveSprints(config, field: sprintField).sprints.compactMap(\.boardID))
        }
        // One board or sprint that cannot be read must not silence the others.
        var active: [SprintRecord] = []
        var failure: Error?
        var allListed = true, checked = 0
        for board in boards.sorted() {
            do {
                active += try await client.fetchBoardSprints(config, boardID: board).filter { $0.state == "active" }
            } catch {
                failure = error
                allListed = false
                ErrorLog.record("Jira", "Sprint em risco (quadro \(board)): \(error)")
            }
        }
        var announced = Set(UserDefaults.standard.stringArray(forKey: Self.announcedKey) ?? [])
        // Forgetting needs the whole list: a board that failed may still have its sprint running.
        if allListed { announced = SprintRisk.prune(announced, active: Set(active.map(\.id))) }
        var changes: [PRChange] = []
        var seen = Set<Int>()
        for sprint in active where seen.insert(sprint.id).inserted {
            do {
                let snapshot = try await client.fetchSprintSnapshot(
                    config, sprint: sprint, sprintField: sprintField, points: fields.points, statuses: statuses)
                let result = SprintRisk.check(snapshot, announced: announced, now: now, calendar: calendar)
                changes += result.changes
                announced = result.announced
                checked += 1
            } catch {
                failure = error
                ErrorLog.record("Jira", "Sprint em risco (\(sprint.name)): \(error)")
            }
        }
        // Nothing at all could be read: try again later.
        if checked == 0, let failure { throw failure }
        UserDefaults.standard.set(announced.sorted(), forKey: Self.announcedKey)
        if !changes.isEmpty { onAlert?(changes) }
        return true
    }
}
