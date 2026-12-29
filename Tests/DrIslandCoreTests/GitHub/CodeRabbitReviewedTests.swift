import Foundation
import Testing

@testable import DrIslandCore

@Suite struct CodeRabbitReviewedTests {
    private func pr(_ head: String, done: Bool?, rejected: Bool = false, draft: Bool = false) -> PullRequest {
        PullRequest(
            number: 8, title: "PR 8", url: URL(string: "https://github.com/o/r/pull/8")!, repository: "o/r", isDraft: draft, ci: .none,
            review: .reviewRequired, hasConflicts: false, role: .authored,
            approvalTally: ApprovalTally(humans: 0, codeRabbit: false, decision: .reviewRequired, codeRabbitRejected: rejected),
            headCommit: head, codeRabbitDone: done)
    }
    private func snap(_ pr: PullRequest) -> PullRequestSnapshot { PullRequestSnapshot(authored: [pr], reviewRequested: []) }
    private func kinds(_ old: [PRFingerprint], _ now: PullRequest) -> [PRChange.Kind] {
        PullRequestDiff.changes(from: old, to: snap(now)).map(\.kind)
    }

    @Test func announcedOnceWhenCodeRabbitFinishesANewCommit() {
        let reviewed = PullRequestDiff.fingerprints(of: snap(pr("a", done: true)))
        let running = PullRequestDiff.fingerprints(of: snap(pr("b", done: false)), keeping: reviewed)
        #expect(kinds(reviewed, pr("b", done: false)) == [])
        #expect(kinds(running, pr("b", done: true)) == [.codeRabbitReviewed])
        // Pushed and reviewed between two readings.
        #expect(kinds(reviewed, pr("b", done: true)) == [.codeRabbitReviewed])
    }

    @Test func anotherPassOverTheSameCommitIsQuiet() {
        let reviewed = PullRequestDiff.fingerprints(of: snap(pr("a", done: true)))
        let again = PullRequestDiff.fingerprints(of: snap(pr("a", done: false)), keeping: reviewed)
        #expect(kinds(again, pr("a", done: true)) == [])
    }

    @Test func itsOwnVerdictSaysEnough() {
        let reviewed = PullRequestDiff.fingerprints(of: snap(pr("a", done: true)))
        #expect(kinds(reviewed, pr("b", done: true, rejected: true)) == [.codeRabbit])
    }

    @Test func quietOnDraftsAndAfterAnOlderCache() {
        let reviewed = PullRequestDiff.fingerprints(of: snap(pr("a", done: true)))
        #expect(kinds(reviewed, pr("b", done: true, draft: true)) == [])
        var legacy = reviewed; legacy[0].codeRabbitDoneCommit = nil
        #expect(kinds(legacy, pr("b", done: true)) == [])
    }

    @Test func readFromTheCodeRabbitCheck() {
        func done(_ nodes: [[String: Any]]) -> Bool? { GitHubParser.codeRabbitDone(rollup: ["contexts": ["nodes": nodes]]) }
        #expect(done([["name": "CodeRabbit", "status": "COMPLETED", "conclusion": "SUCCESS"]]) == true)
        #expect(done([["name": "CodeRabbit", "status": "IN_PROGRESS"]]) == false)
        #expect(done([["context": "CodeRabbit", "state": "PENDING"]]) == false)
        #expect(done([["name": "tests", "status": "COMPLETED", "conclusion": "SUCCESS"]]) == false)
        #expect(GitHubParser.codeRabbitDone(rollup: ["state": "SUCCESS"]) == nil)
    }
}
