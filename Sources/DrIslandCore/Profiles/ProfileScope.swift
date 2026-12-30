import Foundation

/// Which settings belong to a profile, and how the profiles together decide what is read. The names are the
/// UserDefaults keys of the app (`ProfileScopeTests` checks that each one exists there).
public enum ProfileScope {
    public static let layout: Set<String> = [
        "islandLayout", "showSprint", "jiraBacklogEnabled", "showFocus", "showHistory", "showMusic", "showTimeline",
        "showContainers", "showMemory", "showSessions",
    ]
    public static let appearance: Set<String> = [
        "islandTheme", "islandStyle", "islandDensity", "islandTextPercent", "islandGlass",
    ]
    public static let content: Set<String> = [
        "githubIncludeReviewRequests", "jiraApproverEnabled", "showWeekly", "showForecast", "showOwner", "claudeGauge",
        "jiraRowTemplate", "jiraRowCustom", "jiraSort", "jiraSprintGoalFirst", "gitOpenTab", "jiraOpenTab",
    ]
    public static let alerts: Set<String> = [
        "alertPulse", "alertDot", "alertRow", "alertConfetti", "alertBanner", "alertNotification", "alertSound",
        "alertComments", "alertMerged", "alertCIStarted", "alertJira", "sessionAlerts", "alertOnClose",
        "alertSprintRisk",
    ]

    public static let keys: Set<String> = layout.union(appearance).union(content).union(alerts)

    /// Whether a switch is on in any of these profiles: what is read covers all of them, so switching never makes old
    /// items look new.
    public static func anyOn(_ key: String, in profiles: [[String: SettingValue]]) -> Bool {
        profiles.contains { $0[key] == .bool(true) }
    }
}
