import Testing

@testable import DrIslandCore

@Suite struct CIStateTests {
    private let rabbit: [String: Any] = [
        "__typename": "CheckRun", "name": "CodeRabbit", "status": "COMPLETED", "conclusion": "SUCCESS",
        "checkSuite": ["app": ["slug": "coderabbitai"]],
    ]

    private func run(_ name: String, _ status: String = "COMPLETED", _ conclusion: String? = "SUCCESS") -> [String: Any] {
        var node: [String: Any] = ["__typename": "CheckRun", "name": name, "status": status]
        node["conclusion"] = conclusion
        return node
    }

    private func ci(_ nodes: [[String: Any]], state: String = "SUCCESS", more: Bool = false) -> CIState {
        GitHubParser.ci(rollup: ["state": state, "contexts": ["nodes": nodes, "pageInfo": ["hasNextPage": more]]])
    }

    @Test func codeRabbitAloneIsNotCI() {
        #expect(ci([rabbit]) == .none)
        #expect(ci([["__typename": "StatusContext", "context": "CodeRabbit", "state": "PENDING"]], state: "PENDING") == .none)
    }

    @Test func theOtherChecksDecideWhateverCodeRabbitSays() {
        #expect(ci([rabbit, run("tests")]) == .passing)
        #expect(ci([rabbit, run("tests", "IN_PROGRESS", nil)]) == .pending)
        #expect(ci([rabbit, run("lint"), run("tests", "COMPLETED", "FAILURE")]) == .failing)
        #expect(ci([rabbit, ["__typename": "StatusContext", "context": "ci/build", "state": "ERROR"]]) == .failing)
    }

    @Test func skippedChecksDidNotRun() {
        #expect(ci([rabbit, run("tests", "COMPLETED", "SKIPPED"), run("docs", "COMPLETED", "NEUTRAL")]) == .none)
    }

    @Test func aCutListTrustsTheRollupUnlessSomethingAlreadyFailed() {
        #expect(ci([run("a")], state: "PENDING", more: true) == .pending)
        #expect(ci([run("a", "COMPLETED", "FAILURE")], state: "PENDING", more: true) == .failing)
    }

    @Test func noRollupIsNoCI() {
        #expect(GitHubParser.ci(rollup: nil) == .none)
    }
}
