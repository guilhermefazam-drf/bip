import Darwin

/// Pauses, resumes and closes processes of this user. The one place that signals other apps (`ReadOnlyBoundaryTests`):
/// each process is looked up again right before, so a number macOS gave to another one meanwhile is left alone.
public struct ProcessControl: Sendable {
    public struct Result: Equatable, Sendable {
        public let reached: [ProcessIdentity]
        /// Still there, but macOS did not allow it.
        public let refused: Int
    }

    let own: pid_t
    let identify: @Sendable (pid_t) -> ProcessIdentity?
    /// Whether the signal was delivered.
    let deliver: @Sendable (pid_t, Int32) -> Bool

    init(own: pid_t, identify: @escaping @Sendable (pid_t) -> ProcessIdentity?, deliver: @escaping @Sendable (pid_t, Int32) -> Bool) {
        self.own = own
        self.identify = identify
        self.deliver = deliver
    }

    public init() { self.init(own: getpid(), identify: ProcessSampler.identity, deliver: { kill($0, $1) == 0 || errno == ESRCH }) }

    /// `processes`: the app's own first. It is stopped before its helpers and woken after them, so it never waits for one
    /// that stands still.
    public func send(_ signal: ProcessSignal, to processes: [ProcessIdentity]) -> Result {
        var reached: [ProcessIdentity] = [], refused = 0
        for process in signal == .resume ? processes.reversed() : processes {
            guard process.pid > 1, process.pid != own, identify(process.pid) == process else { continue }
            if deliver(process.pid, signal.number) { reached.append(process) } else { refused += 1 }
        }
        return Result(reached: reached, refused: refused)
    }
}
