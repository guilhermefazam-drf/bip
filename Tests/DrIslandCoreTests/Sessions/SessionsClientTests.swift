import Foundation
import Testing

@testable import DrIslandCore

/// Tried against small scripts that stand in for `claude`; no test talks to the real one.
@Suite struct SessionsClientTests {
    private func withClaude<T>(_ script: String, _ body: (SessionsClient, URL) async throws -> T) async throws -> T {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("dr-island-claude-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let claude = folder.appendingPathComponent("claude")
        try "#!/bin/sh\n\(script)\n".write(to: claude, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: claude.path)
        return try await body(SessionsClient(executable: claude.path), folder)
    }

    private func error(_ script: String, timeout: TimeInterval = 10) async throws -> SessionsError? {
        try await withClaude(script) { client, _ in
            do { _ = try await client.list(timeout: timeout) } catch { return error as? SessionsError }
            return nil
        }
    }

    @Test func listsTheSessions() async throws {
        let answer = #"echo '[{"pid":7,"cwd":"/x/shop","kind":"interactive","startedAt":1,"status":"busy"}]'"#
        #expect(try await withClaude(answer) { client, _ in try await client.list() }.map(\.project) == ["shop"])
    }

    /// The one command there is, in no project's folder.
    @Test func asksOnlyForTheList() async throws {
        let sent = try await withClaude(#"{ printf '%s ' "$@"; pwd; } > "$(dirname "$0")/args"; echo '[]'"#) { client, folder in
            _ = try await client.list()
            return try String(contentsOf: folder.appendingPathComponent("args"), encoding: .utf8)
        }
        #expect(sent == "agents --json --all /\n")
    }

    @Test func anOldVersionIsUnsupported() async throws {
        #expect(try await error("echo \"error: unknown option '--json'\" >&2; exit 1") == .unsupported)
        #expect(try await error("echo \"error: unknown command 'agents'\" >&2; exit 1") == .unsupported)
        #expect(try await error("echo 'No agents configured'") == .unsupported)
    }

    @Test func aFailureOnlySaysItsCode() async throws {
        #expect(try await error("echo 'secret session name' >&2; exit 3") == .failed(code: 3))
        #expect(!SessionsError.failed(code: 3).message.contains("secret"))
    }

    @Test func aHungCommandTimesOut() async throws {
        #expect(try await error("exec sleep 20", timeout: 0.3) == .timedOut)
    }

    @Test func aMissingExecutableIsNotInstalled() async {
        await #expect(throws: SessionsError.notInstalled) { try await SessionsClient(executable: "/nowhere/claude").list() }
    }

    @Test func theUsersOwnCopyComesFirst() async throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("dr-island-home-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: home) }
        let bin = home.appendingPathComponent(".local/bin")
        try FileManager.default.createDirectory(at: bin, withIntermediateDirectories: true)
        let claude = bin.appendingPathComponent("claude").path
        #expect(SessionsClient.locate(home: home.path) != claude)
        FileManager.default.createFile(atPath: claude, contents: Data(), attributes: [.posixPermissions: 0o755])
        #expect(SessionsClient.locate(home: home.path) == claude)
    }

    @Test func theEnvironmentIsNotTheOneOfASession() {
        let env = SessionsClient.environment(base: ["HOME": "/Users/eu", "CLAUDECODE": "1", "CLAUDE_CONFIG_DIR": "/x", "PATH": "/x"])
        #expect(env["HOME"] == "/Users/eu")
        #expect(env["CLAUDECODE"] == nil && env["CLAUDE_CONFIG_DIR"] == nil)
        #expect(env["PATH"]?.contains("/usr/bin") == true)
        #expect(env["DISABLE_AUTOUPDATER"] == "1" && env["CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC"] == "1")
    }
}
