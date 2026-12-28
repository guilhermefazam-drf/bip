import Darwin

/// The only signals this app sends to other apps. There is no way to force one to quit.
public enum ProcessSignal: CaseIterable, Sendable {
    case pause, resume, close

    var number: Int32 {
        switch self {
        case .pause: SIGSTOP
        case .resume: SIGCONT
        case .close: SIGTERM
        }
    }
}
