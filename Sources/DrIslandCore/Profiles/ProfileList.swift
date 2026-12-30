import Foundation

/// The profiles and which one is on. The live preferences always belong to the active profile, so its stored values
/// are out of date until another one is switched to.
public struct ProfileList: Codable, Equatable, Sendable {
    public private(set) var profiles: [Profile]
    public private(set) var activeID: UUID

    public static let defaultName = "Predefinido"

    /// Always the same, so that the list stands for the same profile before it is first saved.
    public static let defaultID = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1))

    /// What someone who never made a profile has: one, holding the current settings.
    public init(live: [String: SettingValue], name: String = ProfileList.defaultName, id: UUID = ProfileList.defaultID) {
        profiles = [Profile(id: id, name: name, values: live)]
        activeID = id
    }

    public var active: Profile { profiles.first { $0.id == activeID } ?? profiles[0] }

    /// The values of the profiles that are not on.
    public var inactiveValues: [[String: SettingValue]] { profiles.filter { $0.id != activeID }.map(\.values) }

    /// The one after the active profile, back to the first after the last.
    public var nextID: UUID {
        let index = profiles.firstIndex { $0.id == activeID } ?? 0
        return profiles[(index + 1) % profiles.count].id
    }

    /// Keeps `live` in the profile that leaves and turns `id` on. The values to apply are that profile's; a setting
    /// it does not hold goes back to its default. Nil when there is nothing to switch.
    public func switching(to id: UUID, live: [String: SettingValue]) -> (list: ProfileList, apply: [String: SettingValue])? {
        guard id != activeID, let target = profiles.first(where: { $0.id == id }) else { return nil }
        var list = storing(live)
        list.activeID = id
        return (list, target.values)
    }

    /// A new profile, a copy of the current settings, which becomes the active one: nothing changes on screen.
    public func adding(name: String, live: [String: SettingValue], id: UUID = UUID()) -> ProfileList {
        var list = storing(live)
        list.profiles.append(Profile(id: id, name: unique(name), values: live))
        list.activeID = id
        return list
    }

    public func renaming(_ id: UUID, to name: String) -> ProfileList {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let index = profiles.firstIndex(where: { $0.id == id }) else { return self }
        var list = self
        list.profiles[index].name = trimmed
        return list
    }

    /// The last one stays. Removing the active one turns on the one that follows it, whose values are to be applied.
    public func removing(_ id: UUID) -> (list: ProfileList, apply: [String: SettingValue]?) {
        guard profiles.count > 1, let index = profiles.firstIndex(where: { $0.id == id }) else { return (self, nil) }
        var list = self
        list.profiles.remove(at: index)
        guard id == activeID else { return (list, nil) }
        let target = list.profiles[index % list.profiles.count]
        list.activeID = target.id
        return (list, target.values)
    }

    public func encoded() -> String {
        (try? JSONEncoder().encode(self)).map { String(decoding: $0, as: UTF8.self) } ?? ""
    }

    /// Nil for an empty or damaged value, or one without profiles.
    public static func decode(_ string: String?) -> ProfileList? {
        guard let string, !string.isEmpty,
            var list = try? JSONDecoder().decode(ProfileList.self, from: Data(string.utf8)), !list.profiles.isEmpty
        else { return nil }
        if !list.profiles.contains(where: { $0.id == list.activeID }) { list.activeID = list.profiles[0].id }
        return list
    }

    private func storing(_ live: [String: SettingValue]) -> ProfileList {
        var list = self
        if let index = list.profiles.firstIndex(where: { $0.id == activeID }) { list.profiles[index].values = live }
        return list
    }

    private func unique(_ name: String) -> String {
        let base = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let wanted = base.isEmpty ? "Perfil" : base
        let taken = Set(profiles.map(\.name))
        guard taken.contains(wanted) else { return wanted }
        var number = 2
        while taken.contains("\(wanted) \(number)") { number += 1 }
        return "\(wanted) \(number)"
    }
}
