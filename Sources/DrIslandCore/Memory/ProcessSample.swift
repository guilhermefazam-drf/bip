/// What one reading says about a process of this user.
public struct ProcessSample: Equatable, Sendable {
    public let identity: ProcessIdentity
    public let parent: Int32
    public let path: String
    /// Bytes, as Activity Monitor counts them (`phys_footprint`).
    public let footprint: UInt64
    /// Nanoseconds of CPU since it started.
    public let cpuTime: UInt64
    public let isStopped: Bool
    /// It sits between the mouse or the keyboard and the rest of the Mac (an active event tap).
    public let interceptsInput: Bool
    /// The app macOS runs this process for; only read for web pages, which live outside their browser.
    public let responsiblePath: String?

    public init(
        identity: ProcessIdentity, parent: Int32, path: String, footprint: UInt64, cpuTime: UInt64, isStopped: Bool = false,
        interceptsInput: Bool = false, responsiblePath: String? = nil
    ) {
        self.identity = identity
        self.parent = parent
        self.path = path
        self.footprint = footprint
        self.cpuTime = cpuTime
        self.isStopped = isStopped
        self.interceptsInput = interceptsInput
        self.responsiblePath = responsiblePath
    }
}
