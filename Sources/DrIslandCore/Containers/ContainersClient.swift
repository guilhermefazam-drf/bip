import Foundation

/// Talks to Docker (or anything compatible with it) through the `docker` CLI, only with the commands of `DockerCommand`.
public struct ContainersClient: Sendable {
    public let executable: String
    public let choice: ContainerRuntimeChoice

    /// A listing takes tens of milliseconds; one that takes this long is a runtime that hangs.
    public static let listTimeout: TimeInterval = 10
    /// Docker gives a container 10 s to stop, and a project stops service by service.
    public static let actionTimeout: TimeInterval = 180

    public init(executable: String, choice: ContainerRuntimeChoice = .automatic) {
        self.executable = executable
        self.choice = choice
    }

    /// An app has no shell `PATH`, so the usual places are tried. The runtimes' own folders come last: they are there
    /// even when the links in `/usr/local/bin` are not.
    public static func locate(home: String = NSHomeDirectory()) -> String? {
        let candidates = [
            "/opt/homebrew/bin/docker", "/usr/local/bin/docker", "/usr/bin/docker", "\(home)/.orbstack/bin/docker",
            "\(home)/.docker/bin/docker", "\(home)/.rd/bin/docker", "/Applications/Docker.app/Contents/Resources/bin/docker",
        ]
        return candidates.first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    /// The app behind this client, without asking it anything.
    public func runtime(home: String = NSHomeDirectory()) -> ContainerRuntime {
        .current(choice: choice, config: FileManager.default.contents(atPath: "\(home)/.docker/config.json"), cli: resolvedExecutable)
    }

    private var resolvedExecutable: String { URL(fileURLWithPath: executable).resolvingSymlinksInPath().path }

    public func list(timeout: TimeInterval = listTimeout) async throws -> [Container] {
        ContainerParser.parse(String(decoding: try await run(.list, timeout: timeout), as: UTF8.self))
    }

    public func perform(_ action: ContainerAction, on target: ContainerTarget) async throws {
        _ = try await run(.run(action, target), timeout: Self.actionTimeout)
    }

    // MARK: Errors and environment (pure, tested)

    private func classify(stderr: String, status: Int32) -> ContainersError {
        let text = stderr.lowercased()
        let isStopped = [
            "failed to connect to the docker api", "cannot connect to the docker daemon", "error during connect", "context not found",
        ].contains { text.contains($0) }
        if isStopped {
            return .runtimeStopped(choice.runtime ?? .detect(message: stderr, cli: resolvedExecutable))
        }
        // The last line: Compose prints its progress first.
        guard let last = stderr.split(whereSeparator: \.isNewline).last(where: { !$0.allSatisfy(\.isWhitespace) }) else {
            return .failed("docker terminou com código \(status)")
        }
        let reason = last.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: "Error response from daemon: ", with: "")
        return .failed(String(reason.prefix(200)))
    }

    /// A fixed `PATH` (Compose and the credential helpers are looked up there) and none of the variables that would make
    /// Compose read some file instead of the project it is given.
    static func environment(base: [String: String] = ProcessInfo.processInfo.environment) -> [String: String] {
        var env = base.filter { !$0.key.hasPrefix("COMPOSE_") }
        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
        env["NO_COLOR"] = "1"
        env["DOCKER_CLI_HINTS"] = "false"
        return env
    }

    // MARK: Process

    private func run(_ command: DockerCommand, timeout: TimeInterval) async throws -> Data {
        let arguments = (choice.context.map { ["--context", $0] } ?? []) + (try command.arguments())
        return try await withCheckedThrowingContinuation { continuation in
            // A thread of its own: the call blocks until Docker answers, and an action can take minutes.
            Thread.detachNewThread {
                continuation.resume(with: Result { try launch(arguments, timeout: timeout) })
            }
        }
    }

    private func launch(_ arguments: [String], timeout: TimeInterval) throws -> Data {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.environment = Self.environment()
        // Not in some project's folder, where Compose would pick up its file.
        process.currentDirectoryURL = URL(fileURLWithPath: "/")
        let out = Pipe(), err = Pipe()
        process.standardOutput = out
        process.standardError = err
        process.standardInput = FileHandle.nullDevice
        do { try process.run() } catch { throw ContainersError.notInstalled }

        // Drained at the same time, so a long warning cannot fill its pipe and block the answer.
        let warnings = Drain(err.fileHandleForReading)
        let deadline = Deadline(process, after: timeout)
        let answer = out.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let expired = deadline.cancel()
        let stderr = String(decoding: warnings.wait(), as: UTF8.self)
        if expired { throw ContainersError.timedOut }
        guard process.terminationStatus == 0 else { throw classify(stderr: stderr, status: process.terminationStatus) }
        return answer
    }
}

/// Reads a pipe to its end on a thread of its own.
private final class Drain: @unchecked Sendable {
    private var data = Data()
    private let done = DispatchSemaphore(value: 0)

    init(_ handle: FileHandle) {
        Thread.detachNewThread { [self] in
            data = handle.readDataToEndOfFile()
            done.signal()
        }
    }

    func wait() -> Data {
        done.wait()
        return data
    }
}

/// Ends a process that takes too long: politely, then for good.
private final class Deadline: @unchecked Sendable {
    private let lock = NSLock()
    private var expired = false
    private var finished = false

    init(_ process: Process, after seconds: TimeInterval) {
        let queue = DispatchQueue.global(qos: .utility)
        queue.asyncAfter(deadline: .now() + seconds) { [self] in
            guard expire() else { return }
            process.terminate()
            queue.asyncAfter(deadline: .now() + 2) { [self] in
                if !isFinished { kill(process.processIdentifier, SIGKILL) }
            }
        }
    }

    private var isFinished: Bool { lock.withLock { finished } }

    private func expire() -> Bool {
        lock.withLock {
            if !finished { expired = true }
            return expired
        }
    }

    /// The process ended; true when it was this deadline that ended it.
    func cancel() -> Bool {
        lock.withLock {
            finished = true
            return expired
        }
    }
}
