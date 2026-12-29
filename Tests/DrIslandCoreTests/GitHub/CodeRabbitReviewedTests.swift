import Foundation
import Testing

@testable import DrIslandCore

@Suite struct CodeRabbitReviewedTests {
    private func pr(_ head: String, done: Bool?, running: Bool = false, rejected: Bool = false, draft: Bool = false) -> PullRequest {
        PullRequest(
            number: 8, title: "PR 8", url: URL(string: "https://github.com/o/r/pull/8")!, repository: "o/r", isDraft: draft, ci: .none,
            review: .reviewRequired, hasConflicts: false, role: .authored,
            approvalTally: ApprovalTally(humans: 0, codeRabbit: false, decision: .reviewRequired, codeRabbitRejected: rejected),
            headCommit: head, codeRabbitDone: done, codeRabbitRunning: running)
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

    @Test func announcedOnceWhenCodeRabbitStartsANewCommit() {
        let reviewed = PullRequestDiff.fingerprints(of: snap(pr("a", done: true)))
        // Pushed, but its check is not there yet: nothing to say.
        #expect(kinds(reviewed, pr("b", done: false)) == [])
        #expect(kinds(reviewed, pr("b", done: false, running: true)) == [.codeRabbitStarted])
        let running = PullRequestDiff.fingerprints(of: snap(pr("b", done: false, running: true)), keeping: reviewed)
        #expect(kinds(running, pr("b", done: false, running: true)) == [])
        // Another pass over a commit already reviewed.
        #expect(kinds(reviewed, pr("a", done: false, running: true)) == [])
    }

    @Test func aRunningReviewShortensTheNextReading() {
        #expect(snap(pr("a", done: false, running: true)).nextRefresh(after: 180) == 30)
    }

    @Test func runningIsReadFromTheCheck() {
        func running(_ node: [String: Any]) -> Bool { GitHubParser.codeRabbitRunning(rollup: ["contexts": ["nodes": [node]]]) }
        #expect(running(["name": "CodeRabbit", "status": "IN_PROGRESS"]))
        #expect(!running(["name": "CodeRabbit", "status": "COMPLETED", "conclusion": "SUCCESS"]))
        #expect(!running(["name": "tests", "status": "IN_PROGRESS"]))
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
