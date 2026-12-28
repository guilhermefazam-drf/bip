import AppKit
import Darwin

/// Development aid behind `DR_ISLAND_TRACE_FRAMES=1`: notes when each frame came while the island opens, to count the
/// ones that were missed, and the processor time the app used. It only sees the app's main thread, not the system's
/// compositor.
@MainActor
final class FrameTrace {
    private var ticker: DisplayTicker?
    private var times: [TimeInterval] = []

    func start(window: NSWindow) {
        times = []
        ticker = DisplayTicker(window: window) { [weak self] time in self?.times.append(time) }
    }

    /// Stops and returns the time between each frame and the one before.
    func stop() -> [TimeInterval] {
        ticker?.stop()
        ticker = nil
        return zip(times.dropFirst(), times).map(-)
    }

    /// Frames missed: how many usual intervals fit in each longer one.
    static func dropped(in intervals: [TimeInterval]) -> Int {
        guard !intervals.isEmpty else { return 0 }
        let usual = intervals.sorted()[intervals.count / 2]
        return intervals.reduce(0) { $0 + max(0, Int(($1 / usual).rounded()) - 1) }
    }

    /// Seconds of processor the app has used so far, user and system.
    static func processorTime() -> TimeInterval {
        var usage = rusage()
        getrusage(RUSAGE_SELF, &usage)
        func seconds(_ value: timeval) -> TimeInterval { TimeInterval(value.tv_sec) + TimeInterval(value.tv_usec) / 1_000_000 }
        return seconds(usage.ru_utime) + seconds(usage.ru_stime)
    }
}
