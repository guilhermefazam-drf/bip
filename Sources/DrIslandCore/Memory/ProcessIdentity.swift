/// One process, told apart from a later one that got the same number.
public struct ProcessIdentity: Hashable, Codable, Sendable {
    public let pid: Int32
    /// Microseconds since 1970.
    public let startedAt: UInt64

    public init(pid: Int32, startedAt: UInt64) {
        self.pid = pid
        self.startedAt = startedAt
    }
}
