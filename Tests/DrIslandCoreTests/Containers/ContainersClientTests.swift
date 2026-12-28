import Foundation
import Testing

@testable import DrIslandCore

/// The runner is tried against small scripts that stand in for `docker`; no test talks to a real one.
@Suite struct ContainersClientTests {
    /// A folder of its own per script, removed at the end.
    private func withDocker<T>(_ script: String, _ body: (ContainersClient, URL) async throws -> T) async throws -> T {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("dr-island-docker-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let docker = folder.appendingPathComponent("docker")
        try "#!/bin/sh\n\(script)\n".write(to: docker, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: docker.path)
        return try await body(ContainersClient(executable: docker.path), folder)
    }

    private let row = #"printf 'a1\tshop-api\trunning\tUp 1 minute\tshop\tapi\tFalse\t\t0.0.0.0:80->80/tcp\n'"#

    @Test func listsTheContainers() async throws {
        let found = try await withDocker(row) { client, _ in try await client.list() }
        #expect(found.map(\.id) == ["a1"])
        #expect(found.map(\.ports) == [[80]])
    }

    @Test func handsTheArgumentsOver() async throws {
        let sent = try await withDocker(#"printf '%s\n' "$@" > "$(dirname "$0")/args""#) { client, folder in
            try await client.perform(.stop, on: .project("shop"))
            return try String(contentsOf: folder.appendingPathComponent("args"), encoding: .utf8)
        }
        #expect(sent == "compose\n--project-name\nshop\nstop\n")
    }

    @Test func refusesBeforeLaunching() async throws {
        let launched = try await withDocker(#"touch "$(dirname "$0")/launched""#) { client, folder in
            await #expect(throws: ContainersError.refused("--help")) { try await client.perform(.stop, on: .container(id: "--help")) }
            return FileManager.default.fileExists(atPath: folder.appendingPathComponent("launched").path)
        }
        #expect(!launched)
    }

    @Test func aStoppedRuntimeIsNotAFailure() async throws {
        let messages = [
            "failed to connect to the docker API at unix:///Users/eu/.orbstack/run/docker.sock; check if the path is correct",
            "Cannot connect to the Docker daemon at unix:///Users/eu/.orbstack/run/docker.sock. Is the docker daemon running?",
        ]
        for message in messages {
            try await withDocker("echo '\(message)' >&2; exit 1") { client, _ in
                await #expect(throws: ContainersError.runtimeStopped(.orbStack)) { try await client.list() }
            }
        }
    }

    @Test func aFailureKeepsItsMessage() async throws {
        try await withDocker("echo 'Error response from daemon: port is already allocated' >&2; exit 1") { client, _ in
            await #expect(throws: ContainersError.failed("port is already allocated")) {
                try await client.perform(.start, on: .container(id: "a1"))
            }
        }
    }

    /// Compose prints its progress before what went wrong.
    @Test func aComposeFailureIsItsLastLine() async throws {
        let script = "printf ' Container shop-api  Starting\\nError response from daemon: no such network\\n' >&2; exit 1"
        try await withDocker(script) { client, _ in
            await #expect(throws: ContainersError.failed("no such network")) { try await client.perform(.start, on: .project("shop")) }
        }
    }

    @Test func aSilentFailureSaysItsCode() async throws {
        try await withDocker("exit 7") { client, _ in
            await #expect(throws: ContainersError.failed("docker terminou com código 7")) { try await client.list() }
        }
    }

    @Test func aHungRuntimeTimesOut() async throws {
        let started = Date()
        try await withDocker("exec sleep 20") { client, _ in
            await #expect(throws: ContainersError.timedOut) { try await client.list(timeout: 0.3) }
        }
        #expect(Date().timeIntervalSince(started) < 10)
    }

    /// More than a pipe holds, on both ends at once.
    @Test func longAnswersDoNotBlock() async throws {
        let script = "i=0; while [ $i -lt 3000 ]; do echo 'a warning that is long enough to fill the pipe' >&2; i=$((i+1)); done; \(row)"
        let found = try await withDocker(script) { client, _ in try await client.list() }
        #expect(found.count == 1)
    }

    @Test func aChosenRuntimeIsTheOneAsked() async throws {
        let sent = try await withDocker(#"printf '%s ' "$@" > "$(dirname "$0")/args""#) { client, folder in
            for choice in ContainerRuntimeChoice.allCases {
                try await ContainersClient(executable: client.executable, choice: choice).perform(.stop, on: .project("shop"))
                let file = folder.appendingPathComponent("args")
                try FileManager.default.moveItem(at: file, to: folder.appendingPathComponent(choice.rawValue))
            }
            return try ContainerRuntimeChoice.allCases.map {
                try String(contentsOf: folder.appendingPathComponent($0.rawValue), encoding: .utf8)
            }
        }
        let action = "compose --project-name shop stop "
        #expect(sent == [action, "--context orbstack " + action, "--context desktop-linux " + action])
    }

    /// The chosen app never ran on this Mac: its context does not exist yet.
    @Test func aChosenRuntimeWithoutAContextIsStopped() async throws {
        let message = #"unable to resolve docker endpoint: context "desktop-linux": context not found: open /x/meta.json: no such file"#
        try await withDocker("echo '\(message)' >&2; exit 1") { client, _ in
            await #expect(throws: ContainersError.runtimeStopped(.dockerDesktop)) {
                try await ContainersClient(executable: client.executable, choice: .dockerDesktop).list()
            }
        }
    }

    /// The choice is the app the user means, whatever socket the message names.
    @Test func aStoppedChoiceIsNamedAfterTheChoice() async throws {
        try await withDocker("echo 'failed to connect to the docker API at unix:///var/run/docker.sock' >&2; exit 1") { client, _ in
            await #expect(throws: ContainersError.runtimeStopped(.orbStack)) {
                try await ContainersClient(executable: client.executable, choice: .orbStack).list()
            }
        }
    }

    @Test func aMissingExecutableIsNotInstalled() async {
        await #expect(throws: ContainersError.notInstalled) { try await ContainersClient(executable: "/nowhere/docker").list() }
    }

    @Test func theEnvironmentDoesNotDependOnTheLaunch() {
        let env = ContainersClient.environment(base: [
            "HOME": "/Users/eu", "COMPOSE_FILE": "x.yml", "COMPOSE_PROJECT_NAME": "x", "PATH": "/x",
        ])
        #expect(env["HOME"] == "/Users/eu")
        #expect(env["COMPOSE_FILE"] == nil && env["COMPOSE_PROJECT_NAME"] == nil)
        #expect(env["PATH"]?.contains("/usr/local/bin") == true)
    }
}
