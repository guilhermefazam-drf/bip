/// How short of memory macOS says the Mac is.
public struct MemoryPressure: Equatable, Sendable {
    public enum State: Sendable { case normal, high, critical }
    public let state: State
    /// Percentage.
    public let free: Int

    /// `level`: macOS's own (1 normal, 2 warning, 4 critical).
    public init(level: Int32, free: Int) {
        state = level == 4 ? .critical : level == 2 ? .high : .normal
        self.free = free
    }

    public var text: String {
        let name =
            switch state {
            case .normal: "normal"
            case .high: "alta"
            case .critical: "crítica"
            }
        return "\(name) · \(free) % livre"
    }
}
