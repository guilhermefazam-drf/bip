import Foundation

/// One named arrangement of the island: the values of the settings in `ProfileScope`.
public struct Profile: Codable, Equatable, Sendable, Identifiable {
    public let id: UUID
    public var name: String
    public var values: [String: SettingValue]

    public init(id: UUID = UUID(), name: String, values: [String: SettingValue]) {
        self.id = id
        self.name = name
        self.values = values
    }
}
