import Foundation

/// When to look for a new version and when to say there is one.
public enum UpdatePolicy {
    static let checkEvery: TimeInterval = 24 * 3600
    /// Also how long the app waits between looking at the clock.
    public static let retryInterval: TimeInterval = 3600

    /// At every launch; after that, a day after the last reading that worked, and never twice within an hour.
    public static func isDue(now: Date, checkedAt: Date?, triedAt: Date?, atLaunch: Bool = false) -> Bool {
        if atLaunch { return true }
        // A time in the future means the clock changed: it counts as never.
        func passed(_ interval: TimeInterval, since date: Date?) -> Bool {
            guard let date, date <= now else { return true }
            return now.timeIntervalSince(date) >= interval
        }
        return passed(checkEvery, since: checkedAt) && passed(retryInterval, since: triedAt)
    }

    /// The published version still to be installed; it goes away by itself after updating.
    public static func pending(latest: String?, installed: String) -> Release? {
        guard let latest, let release = Release(tag: latest), let current = AppVersion(installed), release.version > current
        else { return nil }
        return release
    }

    public static func shouldAnnounce(_ release: Release, announced: String?) -> Bool { release.tag != announced }
}
