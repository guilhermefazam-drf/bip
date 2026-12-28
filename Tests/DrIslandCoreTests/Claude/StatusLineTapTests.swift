import Foundation
import Testing

@testable import DrIslandCore

/// The one place the tests start a process: the script is what is being tested. It runs with a made-up home folder.
@Suite struct StatusLineTapTests {
    @Test(arguments: ["echo hi", "a \"b\" 'c' # d", "x=1\nprintf %s \"$x\"", "{ cat; }"])
    func wrappingAndUnwrappingGivesTheSameCommand(_ command: String) {
        #expect(StatusLineTap.unwrap(StatusLineTap.wrap(command)) == .some(command))
    }

    @Test func noStatusLineStaysNone() {
        #expect(StatusLineTap.unwrap(StatusLineTap.wrap(nil)) == .some(nil))
        #expect(StatusLineTap.unwrap("echo hi") == nil)
    }

    private struct Run {
        let output: String
        let status: Int32
        let saved: OfficialUsage?
        let permissions: Int?
    }

    private let input =
        #"{"model":{"id":"x"},"context_window":{"current_usage":null},"cwd":"/Users/x/segredo","rate_limits":{"five_hour":{"used_percentage":23.5,"resets_at":4000000000},"seven_day":{"used_percentage":41,"resets_at":4000001000}}}"#
        + "\n"

    /// Runs the whole command Claude Code would run, after writing `before` as an earlier capture.
    private func run(_ command: String?, input: String, installed: Bool = true, before: String? = nil) throws -> Run {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("dr-island-tap-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: home) }
        let installer = StatusLineInstaller(home: home.path)
        try FileManager.default.createDirectory(at: installer.folder, withIntermediateDirectories: true)
        if installed {
            try (StatusLineTap.script + "\n").write(to: installer.scriptFile, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: installer.scriptFile.path)
        }
        try before.map { try $0.write(to: installer.usageFile, atomically: true, encoding: .utf8) }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sh")
        process.arguments = ["-c", StatusLineTap.wrap(command)]
        process.environment = ["HOME": home.path, "PATH": "/usr/bin:/bin"]
        let stdin = Pipe(), stdout = Pipe()
        process.standardInput = stdin
        process.standardOutput = stdout
        try process.run()
        try stdin.fileHandleForWriting.write(contentsOf: Data(input.utf8))
        try stdin.fileHandleForWriting.close()
        let output = stdout.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        // The saving runs behind: wait for it, or for long enough to know there is none.
        let deadline = Date().addingTimeInterval(2)
        var saved = OfficialUsage.load(from: installer.usageFile)
        while saved?.receivedAt ?? .distantPast < Date().addingTimeInterval(-60), Date() < deadline {
            usleep(20_000)
            saved = OfficialUsage.load(from: installer.usageFile)
        }
        let attributes = try? FileManager.default.attributesOfItem(atPath: installer.usageFile.path)
        return Run(
            output: String(decoding: output, as: UTF8.self), status: process.terminationStatus, saved: saved,
            permissions: attributes?[.posixPermissions] as? Int)
    }

    @Test func theOriginalCommandGetsTheSameInputAndThePercentagesAreSaved() throws {
        let result = try run("cat", input: input)
        #expect(result.output == input && result.status == 0)
        #expect(result.saved?.session?.utilization == 23.5 && result.saved?.weekly?.utilization == 41)
        #expect(result.permissions == 0o600)
    }

    @Test func withTheAppDeletedTheOriginalStillRuns() throws {
        let result = try run("cat", input: input, installed: false)
        #expect(result.output == input && result.saved == nil)
    }

    @Test func theExitCodeOfTheOriginalIsKept() throws {
        let result = try run("exit 3", input: input)
        #expect(result.status == 3)
    }

    @Test func withoutAStatusLineNothingIsShown() throws {
        let result = try run(nil, input: input)
        #expect(result.output == "" && result.saved != nil)
    }

    @Test func aCommandThatDoesNotReadStillGetsItSaved() throws {
        let result = try run("echo ok", input: input)
        #expect(result.saved?.session?.utilization == 23.5)
    }

    /// Too big for the pipe: the passing on fails half-way and the saving must still be clean.
    @Test func aLongInputNobodyReadsStillGetsSaved() throws {
        let long = #"{"padding":""# + String(repeating: "x", count: 150_000) + #"","# + input.dropFirst()
        let result = try run("echo ok", input: long)
        #expect(result.saved?.session?.utilization == 23.5)
    }

    @Test(arguments: [#"{"model":{}}"#, "not json", #"{"rate_limits":{"five_hour":{"used_percentage":"a lot"}}}"#])
    func withoutUsageNothingIsSaved(_ input: String) throws {
        let result = try run("cat", input: input)
        #expect(result.saved == nil)
    }

    /// An idle session sends an old, lower value for the same window.
    @Test func anEarlierWindowDoesNotReplaceALaterOne() throws {
        let before = #"{"five_hour":{"used_percentage":90,"resets_at":4000009000},"received_at":1}"#
        let result = try run("cat", input: input, before: before)
        #expect(result.saved?.session?.utilization == 90)
        #expect(result.saved?.receivedAt == Date(timeIntervalSince1970: 1))
    }

    @Test(arguments: [
        "# off for now", "  # a\n# b", "echo a; \"$HOME/Library/Application Support/DrIsland/usage-tap.sh\" | echo b",
    ])
    func somethingThatCannotBeWrappedIsSaid(_ command: String) {
        #expect(!StatusLineTap.canWrap(command))
    }

    @Test func aLowerValueForTheSameWindowIsIgnored() throws {
        let newer = #"{"five_hour":{"used_percentage":60,"resets_at":4000000000},"received_at":1}"#
        let kept = try run("cat", input: input, before: newer)
        #expect(kept.saved?.session?.utilization == 60)
        let older = #"{"five_hour":{"used_percentage":60,"resets_at":3000000000},"received_at":1}"#
        let replaced = try run("cat", input: input, before: older)
        #expect(replaced.saved?.session?.utilization == 23.5)
    }
}
