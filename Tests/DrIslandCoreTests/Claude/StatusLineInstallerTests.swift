import Foundation
import Testing

@testable import DrIslandCore

/// Always in a made-up home folder, never in the user's.
@Suite struct StatusLineInstallerTests {
    private let file = """
        {
          "model": "opus",
          "statusLine": {"type": "command", "command": "~/.claude/line.sh --x \\"a b\\" # fim", "padding": 0},
          "env": {"TOKEN": "secreto"}
        }

        """

    private func withHome(_ settings: String?, _ body: (StatusLineInstaller) throws -> Void) throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("dr-island-home-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: home) }
        let installer = StatusLineInstaller(home: home.path)
        try FileManager.default.createDirectory(at: home.appendingPathComponent(".claude"), withIntermediateDirectories: true)
        try settings.map { try $0.write(to: installer.settings, atomically: true, encoding: .utf8) }
        try body(installer)
    }

    private func text(_ url: URL) -> String { (try? String(contentsOf: url, encoding: .utf8)) ?? "<ilegível>" }
    private func permissions(_ url: URL) -> Int? {
        (try? FileManager.default.attributesOfItem(atPath: url.path))?[.posixPermissions] as? Int
    }
    private func command(_ installer: StatusLineInstaller) -> String? {
        let object = (try? Data(contentsOf: installer.settings)).flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]
        return (object?["statusLine"] as? [String: Any])?["command"] as? String
    }

    @Test func turningOnWrapsOnlyTheCommandAndKeepsACopy() throws {
        try withHome(file) { installer in
            try installer.install()
            #expect(installer.isInstalled())
            #expect(command(installer) == StatusLineTap.wrap("~/.claude/line.sh --x \"a b\" # fim"))
            let edited = text(installer.settings)
            #expect(edited.contains("\"model\": \"opus\",") && edited.contains("\"padding\": 0},"))
            #expect(edited.contains("\"env\": {\"TOKEN\": \"secreto\"}"))
            #expect(text(installer.backupFile) == file)
            #expect(permissions(installer.backupFile) == 0o600)
            #expect(permissions(installer.scriptFile) == 0o700)
        }
    }

    @Test func offGivesBackTheSameText() throws {
        try withHome(file) { installer in
            try installer.install()
            try installer.install()  // twice
            #expect(text(installer.backupFile) == file)
            let removal = try installer.uninstall()
            #expect(removal == .restored)
            #expect(text(installer.settings) == file)
            #expect(!installer.isInstalled() && !FileManager.default.fileExists(atPath: installer.scriptFile.path))
        }
    }

    @Test(arguments: ["{}", "{\n  \"model\": \"opus\"\n}\n"])
    func withoutAStatusLineOneIsAddedAndTakenOut(_ settings: String) throws {
        try withHome(settings) { installer in
            try installer.install()
            #expect(command(installer) == StatusLineTap.wrap(nil))
            let removal = try installer.uninstall()
            #expect(removal == .restored)
            #expect(text(installer.settings) == settings)
        }
    }

    @Test func withoutAFileOneIsCreated() throws {
        try withHome(nil) { installer in
            try installer.install()
            #expect(installer.isInstalled())
            #expect(permissions(installer.settings) == 0o600)
            let removal = try installer.uninstall()
            #expect(removal == .restored)
            #expect(command(installer) == nil)
        }
    }

    /// Editing something else after turning it on is kept when turning it off.
    @Test func laterChangesElsewhereSurvive() throws {
        try withHome(file) { installer in
            try installer.install()
            try text(installer.settings).replacingOccurrences(of: "opus", with: "sonnet")
                .write(to: installer.settings, atomically: true, encoding: .utf8)
            let removal = try installer.uninstall()
            #expect(removal == .restored)
            #expect(text(installer.settings) == file.replacingOccurrences(of: "opus", with: "sonnet"))
        }
    }

    @Test func aStatusLineChangedByHandIsLeftAlone() throws {
        try withHome(file) { installer in
            try installer.install()
            let mine = "{\"statusLine\": {\"type\": \"command\", \"command\": \"outra\"}}"
            try mine.write(to: installer.settings, atomically: true, encoding: .utf8)
            #expect(!installer.isInstalled())
            let removal = try installer.uninstall()
            #expect(removal == .leftAlone)
            #expect(text(installer.settings) == mine)
        }
    }

    @Test func turningOffWithAStatusLineOfAnotherKindLeavesIt() throws {
        try withHome(file) { installer in
            try installer.install()
            let mine = "{\"statusLine\": {\"type\": \"other\"}}"
            try mine.write(to: installer.settings, atomically: true, encoding: .utf8)
            let removal = try installer.uninstall()
            #expect(removal == .leftAlone)
            #expect(text(installer.settings) == mine)
        }
    }

    @Test func theScriptIsOnlyRewrittenWhenOn() throws {
        try withHome(file) { installer in
            installer.refreshScript()
            #expect(!FileManager.default.fileExists(atPath: installer.scriptFile.path))
            try installer.install()
            try "antigo".write(to: installer.scriptFile, atomically: true, encoding: .utf8)
            installer.refreshScript()
            #expect(text(installer.scriptFile) == StatusLineTap.script + "\n")
            #expect(permissions(installer.scriptFile) == 0o700)
        }
    }

    @Test(arguments: [
        ("{ nope", StatusLineInstaller.Failure.invalidJSON), ("[1]", .invalidJSON), (#"{"statusLine": "x"}"#, .unknownFormat),
        (#"{"statusLine": {"type": "other", "command": "x"}}"#, .unknownFormat), (#"{"statusLine": {}}"#, .unknownFormat),
        (#"{"statusLine": {"command": "  "}}"#, .unknownFormat), (#"{"statusLine": {"command": "a \\"}}"#, .unknownFormat),
    ])
    func whatIsNotUnderstoodIsNotTouched(settings: String, failure: StatusLineInstaller.Failure) throws {
        try withHome(settings) { installer in
            #expect(throws: failure) { try installer.install() }
            #expect(text(installer.settings) == settings)
            #expect(!FileManager.default.fileExists(atPath: installer.scriptFile.path))
        }
    }

    @Test func aReadOnlyFileIsNotTouched() throws {
        try withHome(file) { installer in
            try FileManager.default.setAttributes([.posixPermissions: 0o400], ofItemAtPath: installer.settings.path)
            #expect(throws: StatusLineInstaller.Failure.noPermission) { try installer.install() }
            #expect(text(installer.settings) == file)
        }
    }

    @Test func aLinkStaysALinkAndItsTargetKeepsItsPermissions() throws {
        try withHome(nil) { installer in
            let real = installer.settings.deletingLastPathComponent().appendingPathComponent("real.json")
            try file.write(to: real, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o640], ofItemAtPath: real.path)
            try FileManager.default.createSymbolicLink(at: installer.settings, withDestinationURL: real)
            try installer.install()
            #expect((try? FileManager.default.destinationOfSymbolicLink(atPath: installer.settings.path)) == real.path)
            #expect(permissions(real) == 0o640)
            let removal = try installer.uninstall()
            #expect(removal == .restored)
            #expect(text(real) == file)
        }
    }

    @Test func aLinkWithNothingBehindItIsLeftAsItIs() throws {
        try withHome(nil) { installer in
            let missing = installer.settings.deletingLastPathComponent().appendingPathComponent("gone/real.json")
            try FileManager.default.createSymbolicLink(at: installer.settings, withDestinationURL: missing)
            #expect(throws: StatusLineInstaller.Failure.brokenLink) { try installer.install() }
            #expect((try? FileManager.default.destinationOfSymbolicLink(atPath: installer.settings.path)) == missing.path)
        }
    }

    @Test func aWrapperEditedByHandIsNotWrappedAgain() throws {
        try withHome(file) { installer in
            try installer.install()
            let before = text(installer.backupFile)
            let edited = text(installer.settings).replacingOccurrences(of: "\\n}\"", with: "\\n}; echo extra\"")
            #expect(edited != text(installer.settings))
            try edited.write(to: installer.settings, atomically: true, encoding: .utf8)
            #expect(try installer.uninstall() == .leftAlone)
            #expect(throws: StatusLineInstaller.Failure.unknownFormat) { try installer.install() }
            #expect(text(installer.settings) == edited)
            #expect(text(installer.backupFile) == before)
        }
    }
}
