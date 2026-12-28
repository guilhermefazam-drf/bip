import Foundation
import Testing

@testable import DrIslandCore

/// Tried against `/bin/sh` with small scripts, so nothing has to be installed.
@Suite struct CommandRunnerTests {
    private func run(
        _ script: String, environment: [String: String] = [:], directory: String = "/", timeout: TimeInterval = 10
    ) async throws -> CommandRunner.Output {
        try await CommandRunner(executable: "/bin/sh", environment: environment, directory: directory)
            .run(["-c", script], timeout: timeout)
    }

    private func text(_ data: Data) -> String { String(decoding: data, as: UTF8.self) }

    @Test func handsBackBothOutputs() async throws {
        let result = try await run("echo answer; echo warning >&2")
        #expect(result.status == 0)
        #expect(text(result.output) == "answer\n")
        #expect(text(result.errorOutput) == "warning\n")
    }

    /// What a code means is up to whoever asked, so it is not an error here.
    @Test func aFailureIsAnAnswerWithItsCode() async throws {
        let result = try await run("echo partial; echo reason >&2; exit 7")
        #expect(result.status == 7)
        #expect(text(result.output) == "partial\n")
        #expect(text(result.errorOutput) == "reason\n")
    }

    @Test func aMissingExecutableDoesNotLaunch() async {
        await #expect(throws: CommandRunner.Failure.notLaunched) {
            try await CommandRunner(executable: "/nowhere/tool", environment: [:], directory: "/").run([], timeout: 10)
        }
    }

    @Test func aHungCommandTimesOut() async {
        let started = ContinuousClock.now
        await #expect(throws: CommandRunner.Failure.timedOut) { try await run("exec sleep 20", timeout: 0.3) }
        #expect(ContinuousClock.now - started < .seconds(10))
    }

    /// It ignores the polite request, so it is ended for good.
    @Test func aStubbornCommandTimesOutToo() async {
        let started = ContinuousClock.now
        await #expect(throws: CommandRunner.Failure.timedOut) {
            try await run("trap '' TERM; while :; do :; done", timeout: 0.3)
        }
        #expect(ContinuousClock.now - started < .seconds(10))
    }

    /// Far more than a pipe holds (64 KB), on both ends at once.
    @Test func longOutputsDoNotBlock() async throws {
        let line = String(repeating: "x", count: 99)
        let result = try await run("i=0; while [ $i -lt 3000 ]; do echo \(line); echo \(line) >&2; i=$((i+1)); done")
        #expect(result.output.count == 300_000)
        #expect(result.errorOutput.count == 300_000)
    }

    /// Only what the caller gives: nothing from the app's own environment, folder or input.
    @Test func nothingIsInherited() async throws {
        let result = try await run(
            #"printf '%s|%s|' "$GIVEN" "${HOME-none}"; pwd; cat"#, environment: ["GIVEN": "yes", "PATH": "/bin"], directory: "/usr")
        #expect(text(result.output) == "yes|none|/usr\n")
    }

    /// Not through a shell: an argument stays one argument, whatever it has inside.
    @Test func argumentsAreHandedOverAsTheyAre() async throws {
        let result = try await CommandRunner(executable: "/usr/bin/printf", environment: [:], directory: "/")
            .run(["%s\n", "a b", "$(id); 'x'"], timeout: 10)
        #expect(text(result.output) == "a b\n$(id); 'x'\n")
    }
}
