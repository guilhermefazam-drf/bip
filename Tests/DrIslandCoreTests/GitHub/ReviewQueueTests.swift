import Foundation
import Testing

@testable import DrIslandCore

@Suite struct ReviewQueueTests {
    private let base = SprintParser.parseDate("2026-10-13T09:00:00Z")!

    private func pr(
        _ number: Int, _ title: String, draft: Bool = false, createdAfter hours: Double = 0, requests: [Double] = [],
        firstReview: Double? = nil, humans: Int = 0, rabbit: Bool = false, changes: Bool = false
    ) -> SprintPR {
        SprintPR(
            number: number, title: title, url: URL(string: "https://github.com/acme/app/pull/\(number)")!, repository: "acme/app",
            isDraft: draft, createdAt: base + hours * 3600, requests: requests.map { base + $0 * 3600 },
            firstHumanReview: firstReview.map { base + $0 * 3600 },
            tally: ApprovalTally(humans: humans, codeRabbit: rabbit, decision: .reviewRequired), changesRequested: changes)
    }

    private func queue(open: [SprintPR], recent: [SprintPR] = [], second: Set<String> = []) -> ReviewQueue {
        ReviewQueue.build(open: open, recent: recent, sprintKeys: ["TEP-1", "TEP-2"], secondReviewKeys: second, truncated: false)
    }

    @Test func onlySprintPRsStillWaitingOldestFirst() {
        let result = queue(open: [
            pr(1, "TEP-1 - novo", createdAfter: 10),
            pr(2, "TEP-2 - antigo, pedido de novo", createdAfter: 0, requests: [1, 5]),
            pr(3, "TEP-9 - outra sprint"),
            pr(4, "sem chave"),
            pr(5, "TEP-1 - rascunho", draft: true),
            pr(6, "TEP-1 - aprovado", humans: 1, rabbit: true),
            pr(7, "TEP-1 - alterações", changes: true),
        ])
        #expect(result.waiting.map(\.pr.number) == [2, 1])
        #expect(result.waiting.first?.since == base + 5 * 3600)
        #expect(result.waiting.first?.taskKey == "TEP-2")
    }

    @Test func aSecondReviewTaskStillWaitsWithOneApproval() {
        let one = pr(1, "TEP-1 - x", humans: 1, rabbit: true)
        #expect(queue(open: [one]).waiting.isEmpty)
        #expect(queue(open: [one], second: ["TEP-1"]).waiting.count == 1)
    }

    @Test func typicalFirstReviewIsTheMedianFromTheRequestBeforeIt() {
        let result = queue(
            open: [],
            recent: [
                pr(1, "TEP-1 - a", requests: [1, 30], firstReview: 3),  // 2 h from the first request
                pr(2, "TEP-1 - b", firstReview: 6),  // 6 h from opening
                pr(3, "TEP-2 - c", firstReview: 10),
                pr(4, "TEP-2 - sem review"),
                pr(5, "TEP-9 - outra", firstReview: 100),
            ])
        #expect(result.medianFirstReview == TimeInterval(6 * 3600))
        #expect(queue(open: [], recent: [pr(1, "TEP-1 - a")]).medianFirstReview == nil)
    }

    @Test func durationsReadInHoursThenDays() {
        #expect(ReviewQueue.duration(600) == "menos de 1 h")
        #expect(ReviewQueue.duration(5 * 3600) == "5 h")
        #expect(ReviewQueue.duration(47 * 3600) == "47 h")
        #expect(ReviewQueue.duration(3 * 86_400) == "3 d")
    }
}
