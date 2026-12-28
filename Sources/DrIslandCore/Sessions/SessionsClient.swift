import Foundation

/// Asks Claude Code which sessions it has on this Mac, with the command it documents for other programs. It only reads,
/// and the command is fixed here: there is no way to ask for anything else.
public struct SessionsClient: Sendable {
    public let executable: String

    /// `--all` also lists the background tasks whose process has ended: without it one that finishes just disappears.
    static let arguments = ["agents", "--json", "--all"]
    /// An answer takes less than a tenth of a second.
    public static let timeout: TimeInterval = 10

    public init(executable: String) { self.executable = executable }

    /// An app has no shell `PATH`, so the places its installers use are tried.
    public static func locate(home: String = NSHomeDirectory()) -> String? {
        [
            "\(home)/.local/bin/claude", "/opt/homebrew/bin/claude", "/usr/local/bin/claude", "\(home)/.claude/local/claude",
        ].first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    public func list(timeout: TimeInterval = timeout) async throws -> [AgentSession] {
        // Not in some project's folder, whose settings Claude Code would read.
        let runner = CommandRunner(executable: executable, environment: Self.environment(), directory: "/")
        let answer: CommandRunner.Output
        do {
            answer = try await runner.run(Self.arguments, timeout: timeout)
        } catch CommandRunner.Failure.notLaunched {
            throw SessionsError.notInstalled
        } catch CommandRunner.Failure.timedOut {
            throw SessionsError.timedOut
        }
        guard answer.status == 0 else {
            let complaint = String(decoding: answer.errorOutput, as: UTF8.self).lowercased()
            let isOld = complaint.contains("unknown option") || complaint.contains("unknown command")
            throw isOld ? SessionsError.unsupported : .failed(code: answer.status)
        }
        do { return try AgentSessionParser.parse(answer.output) } catch { throw SessionsError.unsupported }
    }

    /// None of the variables of a session this app may have been started from, and the two that keep the command off the
    /// network: without them it looks for updates, and a reading every few seconds has no business doing that.
    static func environment(base: [String: String] = ProcessInfo.processInfo.environment) -> [String: String] {
        var env = base.filter { !$0.key.hasPrefix("CLAUDE") }
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
        env["NO_COLOR"] = "1"
        env["DISABLE_AUTOUPDATER"] = "1"
        env["CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC"] = "1"
        return env
    }
}
