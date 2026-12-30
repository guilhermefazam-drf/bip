extension IslandBlock {
    /// The connection without which the card stays empty; nil for the cards that need none.
    public var requiredService: Requirement.Service? {
        switch self {
        case .claude, .history, .sessions: .claude
        case .pullRequests: .github
        case .jira, .sprint, .backlog: .jira
        case .focus, .music, .alerts, .briefing, .timeline, .containers, .memory: nil
        }
    }
}
