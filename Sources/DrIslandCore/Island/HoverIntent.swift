import Foundation

/// What to do as the pointer comes over the closed notch or leaves it: show it was noticed and open a moment later, so
/// crossing it on the way to a menu does not open the island. The wait counts from arriving; moving inside does not
/// restart it (unlike `RestingHover`, for the island off the notch).
public struct HoverIntent: Sendable {
    public enum Step: Equatable, Sendable {
        case nothing
        /// The pointer arrived: react now and open after this long if it is still there.
        case notice(openAfter: TimeInterval)
        case open
        /// The pointer left: undo the reaction and do not open.
        case forget
    }

    private var inside = false

    public init() {}

    public mutating func pointer(inside now: Bool, delay: TimeInterval) -> Step {
        guard now != inside else { return .nothing }
        inside = now
        guard now else { return .forget }
        return delay > 0 ? .notice(openAfter: delay) : .open
    }
}
