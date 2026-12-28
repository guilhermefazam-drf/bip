import Foundation

/// Turns the capture on and off in Claude Code's settings. This is the one place the app writes to a file of another
/// tool: only the status line command changes, a copy is kept first, and anything unexpected leaves the file alone.
public struct StatusLineInstaller: Sendable {
    public enum Failure: Error, Equatable {
        case invalidJSON, unknownFormat, noPermission, changed, writeFailed, brokenLink

        public var message: String {
            switch self {
            case .invalidJSON: "O settings.json do Claude Code não é um JSON válido. Corrige-o e tenta outra vez."
            case .unknownFormat: "A status line do settings.json tem um formato que a app não conhece. Nada foi alterado."
            case .noPermission: "Sem permissão para ler ou escrever o settings.json do Claude Code."
            case .changed: "O settings.json mudou a meio. Tenta outra vez."
            case .writeFailed: "Não foi possível escrever no disco. Nada foi alterado."
            case .brokenLink: "O settings.json é uma ligação para um ficheiro que não existe. Nada foi alterado."
            }
        }
    }

    public enum Removal: Equatable, Sendable {
        case restored
        /// The status line was changed outside the app and was left as it is.
        case leftAlone
    }

    public let settings: URL
    public let folder: URL

    public init(home: String = NSHomeDirectory()) {
        let home = URL(fileURLWithPath: home, isDirectory: true)
        settings = home.appendingPathComponent(".claude/settings.json")
        folder = home.appendingPathComponent("Library/Application Support/DrIsland", isDirectory: true)
    }

    public var usageFile: URL { folder.appendingPathComponent("usage.json") }
    public var scriptFile: URL { folder.appendingPathComponent("usage-tap.sh") }
    public var backupFile: URL { folder.appendingPathComponent("settings.json.backup") }

    /// Whether the settings still carry the capture.
    public func isInstalled() -> Bool {
        guard let data = try? Data(contentsOf: settings.resolvingSymlinksInPath()), let line = try? statusLine(in: data),
            let command = line["command"] as? String
        else { return false }
        return StatusLineTap.unwrap(command) != nil
    }

    /// An app update may bring a newer script: written again when the capture is on. Only Dr Island's own file.
    public func refreshScript() {
        if isInstalled() { try? writeScript() }
    }

    public func install() throws {
        // Writing to a link with nothing behind it would replace the link with a file.
        let isLink = (try? FileManager.default.destinationOfSymbolicLink(atPath: settings.path)) != nil
        if isLink, !FileManager.default.fileExists(atPath: settings.path) { throw Failure.brokenLink }
        let target = settings.resolvingSymlinksInPath()
        let original = try read(target)
        let line = try statusLine(in: original ?? Data("{}".utf8))
        if let command = line?["command"] as? String, StatusLineTap.unwrap(command) != nil {
            return try writeScript()  // already on: the backup stays the one from before
        }
        let edited = try wrapping(original ?? Data("{}".utf8), line: line)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            // 600: the original may hold secrets.
            if let original { try replace(backupFile, with: original, permissions: 0o600) }
            try writeScript()
            try FileManager.default.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
        } catch {
            throw Failure.writeFailed
        }
        try swap(target, expecting: original, with: edited)
    }

    public func uninstall() throws -> Removal {
        let target = settings.resolvingSymlinksInPath()
        let current = try read(target)
        var found: [String: Any]?
        // A status line the app does not know is one it did not write: left alone, not an error.
        do { found = try current.flatMap { try statusLine(in: $0) } } catch Failure.unknownFormat {}
        guard let current, let line = found, let command = line["command"] as? String,
            let inner = StatusLineTap.unwrap(command)
        else {
            removeCapture()
            return .leftAlone
        }
        try swap(target, expecting: current, with: restoring(current, to: inner))
        removeCapture()
        return .restored
    }

    // MARK: Editing

    private func object(_ data: Data) throws -> [String: Any] {
        guard let object = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { throw Failure.invalidJSON }
        return object
    }

    /// Nil when there is none; refused when it is not a command of a shape the app can wrap and unwrap.
    private func statusLine(in data: Data) throws -> [String: Any]? {
        guard let value = try object(data)["statusLine"] else { return nil }
        guard let line = value as? [String: Any], (line["type"] as? String ?? "command") == "command",
            let command = line["command"] as? String, StatusLineTap.unwrap(command) != nil || StatusLineTap.canWrap(command)
        else { throw Failure.unknownFormat }
        return line
    }

    private func wrapping(_ data: Data, line: [String: Any]?) throws -> Data {
        guard let text = String(data: data, encoding: .utf8) else { throw Failure.invalidJSON }
        let command = StatusLineTap.wrap(line?["command"] as? String)
        let encoded = JSONMemberEditor.encoded(command)
        let value: String?
        if line != nil {
            value = JSONMemberEditor.value(of: "statusLine", in: text).flatMap {
                JSONMemberEditor.setting("command", to: encoded, in: $0)
            }
        } else {
            value = "{\"type\": \"command\", \"command\": \(encoded)}"
        }
        guard let value, let edited = JSONMemberEditor.setting("statusLine", to: value, in: text) else { throw Failure.unknownFormat }
        try check(Data(edited.utf8), against: data, command: command)
        return Data(edited.utf8)
    }

    private func restoring(_ data: Data, to inner: String?) throws -> Data {
        // Untouched since it was turned on: the copy gives back every byte.
        if let backup = try? Data(contentsOf: backupFile), (try? wrapping(backup, line: statusLine(in: backup))) == data {
            return backup
        }
        guard let text = String(data: data, encoding: .utf8) else { throw Failure.invalidJSON }
        let edited: String?
        if let inner {
            edited = JSONMemberEditor.value(of: "statusLine", in: text).flatMap {
                JSONMemberEditor.setting("command", to: JSONMemberEditor.encoded(inner), in: $0)
            }.flatMap { JSONMemberEditor.setting("statusLine", to: $0, in: text) }
        } else {
            edited = JSONMemberEditor.removing("statusLine", from: text)
        }
        guard let edited else { throw Failure.unknownFormat }
        try check(Data(edited.utf8), against: data, command: inner)
        return Data(edited.utf8)
    }

    /// Read back before writing: every other member has to be as it was, and the command the one meant.
    private func check(_ edited: Data, against data: Data, command: String?) throws {
        var before = try object(data)
        var after = try object(edited)
        let line = after.removeValue(forKey: "statusLine") as? [String: Any]
        before.removeValue(forKey: "statusLine")
        guard NSDictionary(dictionary: before).isEqual(to: after), line?["command"] as? String == command else {
            throw Failure.unknownFormat
        }
    }

    // MARK: Files

    /// Nil when there is no file.
    private func read(_ file: URL) throws -> Data? {
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        guard FileManager.default.isWritableFile(atPath: file.path),
            FileManager.default.isWritableFile(atPath: file.deletingLastPathComponent().path), let data = try? Data(contentsOf: file)
        else { throw Failure.noPermission }
        return data
    }

    private func swap(_ target: URL, expecting: Data?, with data: Data) throws {
        let permissions = (try? FileManager.default.attributesOfItem(atPath: target.path)[.posixPermissions]) as? Int
        guard (try? Data(contentsOf: target)) == expecting else { throw Failure.changed }
        do { try replace(target, with: data, permissions: permissions ?? 0o600) } catch { throw Failure.writeFailed }
    }

    /// Written beside and renamed over, so there is never half a file and never one that others can read.
    private func replace(_ file: URL, with data: Data, permissions: Int) throws {
        let new = file.deletingLastPathComponent().appendingPathComponent(".dr-island-\(UUID().uuidString)")
        guard FileManager.default.createFile(atPath: new.path, contents: data, attributes: [.posixPermissions: permissions]),
            // The creation mask may have taken permissions away.
            (try? FileManager.default.setAttributes([.posixPermissions: permissions], ofItemAtPath: new.path)) != nil,
            rename(new.path, file.path) == 0
        else {
            try? FileManager.default.removeItem(at: new)
            throw Failure.writeFailed
        }
    }

    private func writeScript() throws {
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try replace(scriptFile, with: Data((StatusLineTap.script + "\n").utf8), permissions: 0o700)
        } catch {
            throw Failure.writeFailed
        }
    }

    private func removeCapture() {
        try? FileManager.default.removeItem(at: scriptFile)
        try? FileManager.default.removeItem(at: usageFile)
    }
}
