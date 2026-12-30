import Testing

@testable import DrIslandCore

@Suite struct LaunchPlanTests {
    @Test func emptyPreferencesAreAFirstRun() {
        #expect(LaunchPlan.of(persisted: [String](), done: false, pending: false) == .firstRun)
    }

    @Test func whatMacOSAndTheMigrationWriteDoesNotCount() {
        let keys = ["NSWindow Frame x", "AppleLanguages", "com.apple.thing", "migratedFromTokenIsland"]
        #expect(LaunchPlan.of(persisted: keys, done: false, pending: false) == .firstRun)
    }

    @Test func anyKeyOfTheAppIsAnOldInstallation() {
        #expect(LaunchPlan.of(persisted: ["historyGistLogin"], done: false, pending: false) == .markDone)
    }

    @Test func aLeftAssistantComesBack() {
        #expect(LaunchPlan.of(persisted: ["historySyncMode"], done: false, pending: true) == .resume)
    }

    @Test func doneStaysDone() {
        #expect(LaunchPlan.of(persisted: [String](), done: true, pending: true) == .nothing)
    }
}
