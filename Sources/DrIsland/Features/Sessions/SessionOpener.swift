import AppKit
import DrIslandCore

/// Takes the user to a session: the app it runs in or, for the ones in the background, which have no window, the command
/// that opens it. Nothing is ever sent to the session.
@MainActor
enum SessionOpener {
    enum Outcome { case opened, copied, notFound }

    /// - Parameter readAt: when the session was last seen running. A process that started later only took over its number.
    static func open(_ session: AgentSession, readAt: Date?) -> Outcome {
        if session.attachID != nil {
            guard let command = session.attachCommand else { return .notFound }
            NoteAction.copy(command).perform()
            return .copied
        }
        guard let pid = session.pid, let readAt, let started = ProcessSampler.startDate(of: pid), started <= readAt,
            let app = app(of: pid)
        else { return .notFound }
        // Asked of the system, as a click on the Dock: macOS may ignore an `activate()` that comes from an app in the back.
        if let url = app.bundleURL {
            NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
        } else {
            app.activate()
        }
        return .opened
    }

    /// Terminals that keep their shells in a process apart are only found through who macOS holds responsible for them.
    private static func app(of pid: pid_t) -> NSRunningApplication? {
        ProcessAncestry.closest(to: pid, parent: ProcessSampler.parent, match: windowed)
            ?? ProcessSampler.responsible(for: pid).flatMap(windowed)
    }

    private static func windowed(_ pid: pid_t) -> NSRunningApplication? {
        NSRunningApplication(processIdentifier: pid).flatMap { $0.activationPolicy == .regular ? $0 : nil }
    }
}
