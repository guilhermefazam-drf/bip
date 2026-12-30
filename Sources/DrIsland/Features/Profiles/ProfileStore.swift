import DrIslandCore
import Foundation

/// Reads and writes the profiles. The live preferences are the active profile's, so nothing else in the app has to
/// know about profiles; this is the only place that switches them. Views watch `SettingsKey.profiles`.
enum ProfileStore {
    /// True while a switch is writing the settings one by one: what acts on a change waits for the last write (the
    /// list itself, written after it is false again).
    @MainActor private(set) static var isApplying = false

    private static var defaults: UserDefaults { .standard }

    static var list: ProfileList {
        ProfileList.decode(defaults.string(forKey: SettingsKey.profiles)) ?? ProfileList(live: live())
    }

    /// Records, in the error log, a stored list that cannot be read, before anything writes over it.
    @MainActor static func checkStored() {
        let stored = defaults.string(forKey: SettingsKey.profiles) ?? ""
        if !stored.isEmpty && ProfileList.decode(stored) == nil {
            ErrorLog.record("Perfis", "A lista de perfis guardada não se consegue ler: \(stored.prefix(400))")
        }
    }

    @MainActor static func activate(_ id: UUID) {
        guard let change = list.switching(to: id, live: live()) else { return }
        apply(change.apply)
        save(change.list)
    }

    @MainActor static func activateNext() { activate(list.nextID) }

    @MainActor static func add(name: String) { save(list.adding(name: name, live: live())) }

    @MainActor static func rename(_ id: UUID, to name: String) { save(list.renaming(id, to: name)) }

    @MainActor static func remove(_ id: UUID) {
        let change = list.removing(id)
        if let values = change.apply { apply(values) }
        save(change.list)
    }

    /// The profiles that are not on; a setting one does not hold has its default.
    static var inactive: [[String: SettingValue]] {
        guard let list = ProfileList.decode(defaults.string(forKey: SettingsKey.profiles)) else { return [] }
        let fallback = registered
        return list.inactiveValues.map { fallback.merging($0) { _, stored in stored } }
    }

    /// The live settings, then those of each profile that is not on.
    static var everyProfile: [[String: SettingValue]] { [live()] + inactive }

    /// Whether a switch is on here or in another profile: for what is read, not for what is shown.
    static func anyOn(_ key: String) -> Bool {
        defaults.bool(forKey: key) || ProfileScope.anyOn(key, in: inactive)
    }

    /// Whether any profile wants to hear about this kind of change.
    static func anyAllows(_ kind: PRChange.Kind) -> Bool {
        Settings.allows(kind) || inactive.contains { allows(kind, in: $0) }
    }

    static func allows(_ kind: PRChange.Kind, in values: [String: SettingValue]) -> Bool {
        AlertPreferences.allows(kind) { values[$0] == .bool(true) }
    }

    private static var registered: [String: SettingValue] {
        SyncedSettings.converted(defaults.volatileDomain(forName: UserDefaults.registrationDomain))
            .filter { ProfileScope.keys.contains($0.key) }
    }

    private static func live() -> [String: SettingValue] {
        SyncedSettings.values().filter { ProfileScope.keys.contains($0.key) }
    }

    @MainActor private static func apply(_ values: [String: SettingValue]) {
        guard !DemoData.isOn else { return }  // a test run leaves the settings alone
        isApplying = true
        defer { isApplying = false }
        // A setting the profile does not hold goes back to its default, not to the previous profile's value.
        for key in ProfileScope.keys where values[key] == nil { defaults.removeObject(forKey: key) }
        SyncedSettings.apply(values)
    }

    private static func save(_ list: ProfileList) {
        guard !DemoData.isOn else { return }
        defaults.set(list.encoded(), forKey: SettingsKey.profiles)
    }
}
