import Foundation
import Testing

@testable import DrIslandCore

@Suite struct SprintPRSearchTests {
    @Test func theQueryIsReadOnlyAndCarriesScopeAndCursor() throws {
        let open = SprintPRSearch.arguments(.open, qualifiers: "org:acme", after: nil)
        try GitHubReadOnlyGuard.validate(open)
        #expect(open.contains("q=is:pr is:open draft:false archived:false sort:created-asc org:acme"))
        #expect(!open.contains { $0.hasPrefix("after=") })
        let since = SprintPRSearch.arguments(
            .created(since: SprintParser.parseDate("2026-10-12T09:00:00.000Z")!, until: nil), qualifiers: "repo:acme/app", after: "abc")
        try GitHubReadOnlyGuard.validate(since)
        #expect(since.contains("q=is:pr archived:false created:>=2026-10-12 sort:updated-desc repo:acme/app"))
        #expect(since.contains("after=abc"))
    }

    @Test func aClosedSprintSearchesOnlyItsOwnDays() {
        let kind = SprintPRSearch.Kind.created(
            since: SprintParser.parseDate("2026-09-14T09:00:00.000Z")!, until: SprintParser.parseDate("2026-09-25T18:00:00.000Z")!)
        let arguments = SprintPRSearch.arguments(kind, qualifiers: "org:acme", after: nil)
        #expect(arguments.contains("q=is:pr archived:false created:2026-09-14..2026-09-25 sort:updated-desc org:acme"))
    }

    @Test func scopeComesFromSettingsOrFromTheOwnersOfKnownRepositories() {
        #expect(SprintPRSearch.qualifiers(scope: "acme, acme/app", knownRepositories: ["x/y"]) == "org:acme repo:acme/app")
        #expect(SprintPRSearch.qualifiers(scope: "", knownRepositories: ["beta/b", "acme/a", "acme/c", ""]) == "org:acme org:beta")
        #expect(SprintPRSearch.qualifiers(scope: "", knownRepositories: []) == nil)
    }

    @Test func readsAPageAndItsCursor() throws {
        let json = """
            {"data":{"search":{"pageInfo":{"hasNextPage":true,"endCursor":"c1"},"nodes":[
              {"number":7,"title":"TEP-1 - Login","url":"https://github.com/acme/app/pull/7","isDraft":false,
               "createdAt":"2026-10-13T09:00:00Z","author":{"login":"ana"},"repository":{"nameWithOwner":"acme/app"},
               "reviewDecision":"REVIEW_REQUIRED",
               "latestOpinionatedReviews":{"nodes":[{"state":"APPROVED","author":{"login":"coderabbitai"}}]},
               "reviews":{"nodes":[
                 {"submittedAt":"2026-10-13T10:00:00Z","author":{"login":"coderabbitai"}},
                 {"submittedAt":"2026-10-13T11:00:00Z","author":{"login":"ana"}},
                 {"submittedAt":"2026-10-13T12:00:00Z","author":{"__typename":"Bot","login":"copilot"}},
                 {"submittedAt":"2026-10-14T09:00:00Z","author":{"login":"rui"}}]},
               "timelineItems":{"nodes":[{"createdAt":"2026-10-13T09:30:00Z"},{"createdAt":"2026-10-15T09:00:00Z"}]}},
              {}
            ]}}}
            """
        let page = try SprintPRSearch.parse(Data(json.utf8))
        #expect(page.next == "c1")
        #expect(page.prs.count == 1)
        let pr = try #require(page.prs.first)
        #expect(pr.tally.codeRabbit && pr.tally.humans == 0)
        #expect(!pr.changesRequested)
        #expect(pr.requests.count == 2)
        #expect(pr.firstHumanReview == SprintParser.parseDate("2026-10-14T09:00:00Z"))
    }

    @Test func aReplyWithoutASearchIsAnError() {
        #expect(throws: (any Error).self) { try SprintPRSearch.parse(Data(#"{"errors":[]}"#.utf8)) }
    }
}
