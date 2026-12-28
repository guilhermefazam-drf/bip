import CoreGraphics
import Darwin
import Foundation

/// Reads this user's processes straight from macOS (`libproc`): a few milliseconds and no process started. Those of the
/// system or of other users cannot be read without an administrator's rights.
public struct ProcessSampler: Sendable {
    public init() {}

    public func samples() -> [ProcessSample] {
        let user = getuid(), intercepting = Self.interceptingInput(), clock = Self.clock
        return Self.pids().compactMap { pid in
            guard pid > 1, let info = Self.info(pid), info.pbi_uid == user, info.pbi_status != UInt32(SZOMB), let usage = Self.usage(pid)
            else {
                return nil
            }
            let path = Self.path(pid)
            return ProcessSample(
                identity: Self.identity(info), parent: Int32(bitPattern: info.pbi_ppid), path: path, footprint: usage.ri_phys_footprint,
                cpuTime: UInt64(Double(usage.ri_user_time + usage.ri_system_time) * clock), isStopped: info.pbi_status == UInt32(SSTOP),
                interceptsInput: intercepting.contains(pid),
                responsiblePath: path.contains("/com.apple.WebKit.") ? Self.responsible(pid).map(Self.path) : nil)
        }
    }

    public func pressure() -> MemoryPressure {
        MemoryPressure(
            level: Self.number("kern.memorystatus_vm_pressure_level") ?? 1, free: Int(Self.number("kern.memorystatus_level") ?? 0))
    }

    public static func isStopped(_ pid: pid_t) -> Bool { info(pid)?.pbi_status == UInt32(SSTOP) }

    public static func isRunning(_ process: ProcessIdentity) -> Bool { identity(process.pid) == process }

    /// Nil for one that already exited. Unlike the rest, it also answers for other users' processes: Terminal runs its shells
    /// under a `login` that belongs to the system.
    public static func parent(of pid: pid_t) -> pid_t? {
        var info = proc_bsdshortinfo()
        let size = Int32(MemoryLayout<proc_bsdshortinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDT_SHORTBSDINFO, 0, &info, size) == size, info.pbsi_ppid > 0 else { return nil }
        return pid_t(bitPattern: info.pbsi_ppid)
    }

    /// The app macOS answers to for this process (the one asked for its permissions), when it is not the process itself.
    public static func responsible(for pid: pid_t) -> pid_t? { responsible(pid) }

    public static func startDate(of pid: pid_t) -> Date? {
        identity(pid).map { Date(timeIntervalSince1970: Double($0.startedAt) / 1_000_000) }
    }

    static func identity(_ pid: pid_t) -> ProcessIdentity? { info(pid).map(identity) }

    private static func identity(_ info: proc_bsdinfo) -> ProcessIdentity {
        ProcessIdentity(pid: Int32(bitPattern: info.pbi_pid), startedAt: info.pbi_start_tvsec * 1_000_000 + info.pbi_start_tvusec)
    }

    private static func pids() -> [pid_t] {
        // Room for the ones that start between the two calls.
        var pids = [pid_t](repeating: 0, count: Int(max(proc_listallpids(nil, 0), 0)) + 64)
        let count = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        return Array(pids.prefix(Int(max(count, 0))))
    }

    private static func info(_ pid: pid_t) -> proc_bsdinfo? {
        var info = proc_bsdinfo()
        let size = Int32(MemoryLayout<proc_bsdinfo>.size)
        return proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &info, size) == size ? info : nil
    }

    private static func usage(_ pid: pid_t) -> rusage_info_v4? {
        var usage = rusage_info_v4()
        let result = withUnsafeMutablePointer(to: &usage) {
            $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) }
        }
        return result == 0 ? usage : nil
    }

    private static func path(_ pid: pid_t) -> String {
        var buffer = [UInt8](repeating: 0, count: 4 * Int(MAXPATHLEN))
        let length = proc_pidpath(pid, &buffer, UInt32(buffer.count))
        return String(decoding: buffer.prefix(Int(max(length, 0))), as: UTF8.self)
    }

    /// Nanoseconds in a unit of the kernel's clock.
    private static let clock: Double = {
        var base = mach_timebase_info()
        mach_timebase_info(&base)
        return base.denom == 0 ? 1 : Double(base.numer) / Double(base.denom)
    }()

    private static func number(_ name: String) -> Int32? {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        return sysctlbyname(name, &value, &size, nil, 0) == 0 ? value : nil
    }

    private static func interceptingInput() -> Set<pid_t> {
        var count: UInt32 = 0
        guard CGGetEventTapList(0, nil, &count) == .success, count > 0 else { return [] }
        var taps = [CGEventTapInformation](repeating: CGEventTapInformation(), count: Int(count))
        guard CGGetEventTapList(count, &taps, &count) == .success else { return [] }
        // Switched off for now or not: it may come back at any moment.
        return Set(taps.prefix(Int(count)).filter { $0.options == .defaultTap }.map(\.tappingProcess))
    }

    /// Not in the public headers: without it, web pages are listed apart from their browser.
    private static let responsibility: (@convention(c) (pid_t) -> pid_t)? = {
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "responsibility_get_pid_responsible_for_pid") else { return nil }
        return unsafeBitCast(symbol, to: (@convention(c) (pid_t) -> pid_t).self)
    }()

    private static func responsible(_ pid: pid_t) -> pid_t? { responsibility.map { $0(pid) }.flatMap { $0 > 1 && $0 != pid ? $0 : nil } }
}
