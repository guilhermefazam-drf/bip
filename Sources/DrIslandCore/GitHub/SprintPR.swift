import Foundation

/// A pull request as the sprint's review queue needs it, anyone's.
public struct SprintPR: Equatable, Sendable {
    public var number: Int
    public var title: String
    public var url: URL
    public var repository: String
    public var isDraft: Bool
    public var createdAt: Date
    /// When a review was asked for, oldest first.
    public var requests: [Date]
    /// The first review by a person who is neither the author nor CodeRabbit.
    public var firstHumanReview: Date?
    public var tally: ApprovalTally
    public var changesRequested: Bool

    public init(
        number: Int, title: String, url: URL, repository: String, isDraft: Bool, createdAt: Date, requests: [Date],
        firstHumanReview: Date?, tally: ApprovalTally, changesRequested: Bool
    ) {
        self.number = number; self.title = title; self.url = url; self.repository = repository; self.isDraft = isDraft
        self.createdAt = createdAt; self.requests = requests; self.firstHumanReview = firstHumanReview; self.tally = tally
        self.changesRequested = changesRequested
    }
}
