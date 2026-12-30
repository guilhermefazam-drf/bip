import Foundation

/// The sprint's PRs waiting for review, oldest first, and how long a first review usually takes. A team figure: nothing
/// here is counted per person.
public struct ReviewQueue: Equatable, Sendable {
    public struct Entry: Equatable, Sendable, Identifiable {
        public var pr: SprintPR
        public var taskKey: String
        /// Waiting since the latest review request, or since it was opened.
        public var since: Date
        public var id: URL { pr.url }

        public init(pr: SprintPR, taskKey: String, since: Date) {
            self.pr = pr; self.taskKey = taskKey; self.since = since
        }
    }

    public var waiting: [Entry]
    /// Median time from asking (or opening) to the first review by a person; nil with no review yet.
    public var medianFirstReview: TimeInterval?
    /// GitHub had more results than were read.
    public var truncated: Bool

    public init(waiting: [Entry], medianFirstReview: TimeInterval?, truncated: Bool) {
        self.waiting = waiting; self.medianFirstReview = medianFirstReview; self.truncated = truncated
    }

    public static func build(
        open: [SprintPR], recent: [SprintPR], sprintKeys: Set<String>, secondReviewKeys: Set<String>, truncated: Bool
    ) -> ReviewQueue {
        func key(_ pr: SprintPR) -> String? { JiraKeys.extract(from: pr.title).first { sprintKeys.contains($0) } }
        let waiting = open.compactMap { pr -> Entry? in
            guard !pr.isDraft, !pr.changesRequested, let task = key(pr) else { return nil }
            let required = ApprovalRule.requiredHumans(title: pr.title, secondReviewKeys: secondReviewKeys)
            let state = pr.tally.review(required: required)
            guard state != .approved, state != .changesRequested else { return nil }
            return Entry(pr: pr, taskKey: task, since: pr.requests.last ?? pr.createdAt)
        }.sorted { $0.since < $1.since }
        let waits = recent.compactMap { pr -> TimeInterval? in
            guard key(pr) != nil, let reviewed = pr.firstHumanReview else { return nil }
            let asked = pr.requests.first { $0 <= reviewed } ?? pr.createdAt
            return max(reviewed.timeIntervalSince(asked), 0)
        }
        return ReviewQueue(waiting: waiting, medianFirstReview: FlowMetrics.median(waits), truncated: truncated)
    }

    /// «5 h», «3 d» (from two days on).
    public static func duration(_ seconds: TimeInterval) -> String {
        let hours = Int(seconds / 3600)
        if hours < 1 { return "menos de 1 h" }
        return hours < 48 ? "\(hours) h" : "\(hours / 24) d"
    }
}
