import Darwin
import Foundation
import Testing

@testable import DrIslandCore

/// Made-up processes for the rules, and real ones that the test itself starts (`/bin/sleep`) for the macOS side.
@Suite struct ProcessControlTests {
    private final class Sent: @unchecked Sendable { var signals: [(pid_t, Int32)] = [] }

    private func control(_ sent: Sent, alive: [ProcessIdentity], failing: Set<pid_t> = []) -> ProcessControl {
        ProcessControl(
            own: 999, identify: { pid in alive.first { $0.pid == pid } },
            deliver: { pid, signal in
                sent.signals.append((pid, signal))
                return !failing.contains(pid)
            })
    }

    @Test func signalsOnlyWhoIsStillThere() {
        let sent = Sent(), a = ProcessIdentity(pid: 10, startedAt: 1), reused = ProcessIdentity(pid: 11, startedAt: 1)
        let result = control(sent, alive: [a, ProcessIdentity(pid: 11, startedAt: 2)]).send(
            .pause, to: [a, reused, ProcessIdentity(pid: 12, startedAt: 1)])
        #expect(sent.signals.map(\.0) == [10])
        #expect(sent.signals.map(\.1) == [SIGSTOP])
        #expect(result == ProcessControl.Result(reached: [a], refused: 0))
    }

    @Test func neverTheIslandNorTheFirstProcess() {
        let sent = Sent(), forbidden = [0, 1, -1, 999].map { ProcessIdentity(pid: $0, startedAt: 1) }
        for signal in ProcessSignal.allCases { #expect(control(sent, alive: forbidden).send(signal, to: forbidden).reached.isEmpty) }
        #expect(sent.signals.isEmpty)
    }

    @Test func countsTheOnesMacOSRefused() {
        let sent = Sent(), a = ProcessIdentity(pid: 10, startedAt: 1), b = ProcessIdentity(pid: 11, startedAt: 1)
        #expect(control(sent, alive: [a, b], failing: [11]).send(.close, to: [a, b]) == .init(reached: [a], refused: 1))
    }

    /// The parent is stopped first and woken last, so it never sees its helpers stand still.
    @Test func resumesInTheOppositeOrder() {
        let sent = Sent(), all = [10, 11, 12].map { ProcessIdentity(pid: $0, startedAt: 1) }
        _ = control(sent, alive: all).send(.resume, to: all)
        #expect(sent.signals.map(\.0) == [12, 11, 10])
        #expect(sent.signals.allSatisfy { $0.1 == SIGCONT })
    }

    @Test func neverForces() { #expect(Set(ProcessSignal.allCases.map(\.number)) == [SIGSTOP, SIGCONT, SIGTERM]) }

    @Test func pausesResumesAndClosesARealProcess() async throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/sleep")
        process.arguments = ["30"]
        try process.run()
        defer { if process.isRunning { kill(process.processIdentifier, SIGKILL) } }
        let pid = process.processIdentifier, sampler = ProcessSampler(), control = ProcessControl()
        func sample() -> ProcessSample? { sampler.samples().first { $0.identity.pid == pid } }
        func wait(until condition: () -> Bool) async -> Bool {
            for _ in 0..<100 where !condition() { try? await Task.sleep(for: .milliseconds(20)) }
            return condition()
        }
        let found = try #require(sample())
        #expect(found.path == "/bin/sleep")
        #expect(found.parent == getpid())
        #expect(found.footprint > 0)
        #expect(!found.isStopped)
        #expect(control.send(.pause, to: [found.identity]).reached == [found.identity])
        #expect(await wait { sample()?.isStopped == true })
        #expect(ProcessSampler.isStopped(pid))
        #expect(control.send(.resume, to: [found.identity]).reached == [found.identity])
        #expect(await wait { sample()?.isStopped == false })
        #expect(control.send(.close, to: [found.identity]).reached == [found.identity])
        #expect(await wait { !process.isRunning })
        #expect(process.terminationReason == .uncaughtSignal && process.terminationStatus == SIGTERM)
    }

    @Test func readsThePressure() { #expect((0...100).contains(ProcessSampler().pressure().free)) }
}
