/// How much of a PR's Jira task its row shows. A narrow column has no room for all of it, so the row takes the first
/// step that fits; the key goes before the status because the tip, and the click, still tell which task it is.
public enum LinkedTaskDetail: Hashable, Sendable {
    /// Icon, key and status.
    case full
    /// Icon and status.
    case status
    case icon

    public var showsKey: Bool { self == .full }
    public var showsStatus: Bool { self != .icon }

    /// From the most to the least it can show. A task that was not read has no status to keep.
    public static func steps(hasStatus: Bool) -> [LinkedTaskDetail] { hasStatus ? [.full, .status, .icon] : [.full, .icon] }
}
