import Testing

@testable import DrIslandCore

@Suite struct RequirementTests {
    @Test func gitHubErrorsSayWhatIsMissing() {
        #expect(Requirement.github(.notInstalled) == .missingTool)
        #expect(Requirement.github(.notAuthenticated) == .signedOut)
        #expect(Requirement.github(.failed("HTTP 404: Not Found")) == .missingPermission)
        #expect(Requirement.github(.failed("boom")) == .failed("boom"))
    }

    @Test func claudeWithoutCredentialsDependsOnTheCommandBeingThere() {
        #expect(Requirement.claude(.noCredentials, installed: false) == .missingTool)
        #expect(Requirement.claude(.noCredentials, installed: true) == .signedOut)
        #expect(Requirement.claude(.rateLimited(retryAfter: nil), installed: false) == .ready)
    }

    @Test func jiraWithoutAnAcceptedAccountIsSignedOut() {
        #expect(Requirement.jira(.notConfigured) == .signedOut)
        #expect(Requirement.jira(.unauthorized) == .signedOut)
    }

    @Test func onlyTerminalFixesHaveACommand() {
        #expect(Requirement(.github, .signedOut).command == "gh auth login")
        #expect(Requirement(.jira, .signedOut).command == nil)
        #expect(Requirement(.github, .ready).command == nil)
    }

    @Test func eachCardNamesItsConnection() {
        #expect(IslandBlock.sprint.requiredService == .jira)
        #expect(IslandBlock.pullRequests.requiredService == .github)
        #expect(IslandBlock.music.requiredService == nil)
    }
}
