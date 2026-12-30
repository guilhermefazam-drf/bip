import Testing

@testable import DrIslandCore

@Suite struct AlertPreferencesTests {
    @Test func reviewRequestsFollowTheReviewList() {
        #expect(!AlertPreferences.allows(.reviewRequested) { _ in false })
        #expect(AlertPreferences.allows(.reviewRequested) { $0 == "githubIncludeReviewRequests" })
    }

    @Test func sessionsNeedTheAlertAndTheCard() {
        #expect(!AlertPreferences.allows(.sessionDone) { $0 == "sessionAlerts" })
        #expect(AlertPreferences.allows(.sessionDone) { _ in true })
    }

    @Test func aKindWithoutASwitchAlwaysAlerts() {
        #expect(AlertPreferences.allows(.ciFailed) { _ in false })
    }
}
