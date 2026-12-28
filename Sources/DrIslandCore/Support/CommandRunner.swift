import Foundation

/// Runs one command-line tool to its end, with a time limit, and hands back what it said. The environment and the folder
/// are the caller's, and there is no input: nothing is inherited from the app. What may be run is up to each caller.
struct CommandRunner: Sendable {
    let executable: String
    let environment: [String: String]
    let directory: String

    struct Output: Equatable, Sendable {
        let status: Int32
        let output: Data
        let errorOutput: Data
    }

    enum Failure: Error, Equatable {
        case notLaunched
        case timedOut
    }

    func run(_ arguments: [String], timeout: TimeInterval) async throws -> Output {
        try await withCheckedThrowingContinuation { continuation in
            // A thread of its own: the call blocks until the tool ends, which can take minutes.
            Thread.detachNewThread {
                continuation.resume(with: Result { try launch(arguments, timeout: timeout) })
            }
        }
    }

    private func launch(_ arguments: [String], timeout: TimeInterval) throws -> Output {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.environment = environment
        process.currentDirectoryURL = URL(fileURLWithPath: directory)
        let out = Pipe(), err = Pipe()
        process.standardOutput = out
        process.standardError = err
        process.standardInput = FileHandle.nullDevice
        do { try process.run() } catch { throw Failure.notLaunched }

        // Drained at the same time, so a long warning cannot fill its pipe and block the answer.
        let warnings = Drain(err.fileHandleForReading)
        let deadline = Deadline(process, after: timeout)
        let answer = out.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let expired = deadline.cancel()
        let errorOutput = warnings.wait()
        if expired { throw Failure.timedOut }
        return Output(status: process.terminationStatus, output: answer, errorOutput: errorOutput)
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
