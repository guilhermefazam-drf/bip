import AppKit
import DrIslandCore

extension AlertEntry {
    /// The PR's page, or the Jira task's, when the entry points at one.
    var destination: URL? {
        switch source {
        case .pullRequests: return prID.hasPrefix("http") ? URL(string: prID) : nil
        case .jira:
            guard prID.hasPrefix("jira-"),
                let site = JiraClient.normalizedSite(UserDefaults.standard.string(forKey: SettingsKey.jiraSite) ?? "")
            else { return nil }
            return site.appendingPathComponent("browse/" + prID.dropFirst("jira-".count))
        case .sprint: return nil
        }
    }

    /// What clicking the entry does: opens its page on the web, or «Gestão» for a sprint alert; nil when it leads nowhere.
    var open: (() -> Void)? {
        if source == .sprint {
            guard Settings.showManagement else { return nil }
            return { NotificationCenter.default.post(name: .openManagement, object: nil) }
        }
        return destination.map { url in { _ = NSWorkspace.shared.open(url) } }
    }
}
