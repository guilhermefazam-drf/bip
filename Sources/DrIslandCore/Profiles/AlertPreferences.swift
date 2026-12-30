import Foundation

/// Which kinds of change a profile wants to hear about, from its switches.
public enum AlertPreferences {
    /// `isOn` answers for one of the profile's settings (the keys in `ProfileScope`).
    public static func allows(_ kind: PRChange.Kind, isOn: (String) -> Bool) -> Bool {
        switch kind {
        case .left: isOn("alertOnClose")
        case .merged: isOn("alertMerged")
        case .ciStarted, .codeRabbitStarted: isOn("alertCIStarted")
        case .newComment, .mentioned: isOn("alertComments")
        case .reviewRequested, .newCommits: isOn("githubIncludeReviewRequests")
        case .jiraNew, .jiraStatus, .jiraComment, .jiraApprovers: isOn("alertJira")
        case .sessionWaiting, .sessionDone, .sessionFailed: isOn("sessionAlerts") && isOn("showSessions")
        case .sprintRisk: isOn("alertSprintRisk")
        default: true
        }
    }
}
