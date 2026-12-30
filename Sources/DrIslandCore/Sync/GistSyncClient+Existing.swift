extension GistSyncClient {
    /// The setup already backed up in the user's account.
    public struct Existing: Equatable, Sendable {
        public let gistID: String
        public let login: String
        public let settings: SettingsBackup
    }

    /// Looks for a backup with settings in it. Reads only: nothing is created or changed.
    public func existingSettings() throws -> Existing? {
        let login = try login()
        guard let id = try find(), let settings = try readSettings(id: id) else { return nil }
        return Existing(gistID: id, login: login, settings: settings)
    }
}
