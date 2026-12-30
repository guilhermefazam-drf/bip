import Testing

@testable import DrIslandCore

@Suite struct ScreenChoiceTests {
    private let connected = ["mac", "one", "two"]

    @Test func switchingOneOffKeepsTheOthers() {
        #expect(ScreenChoice.toggling("two", connected: connected, shown: ["mac", "one", "two"], disabled: "") == "two")
    }

    @Test func switchingItBackOnClearsIt() {
        #expect(ScreenChoice.toggling("two", connected: connected, shown: ["mac", "one"], disabled: "two") == "")
    }

    @Test func aDisconnectedScreenKeepsItsChoice() {
        #expect(ScreenChoice.toggling("one", connected: ["mac", "one"], shown: ["mac", "one"], disabled: "two") == "one,two")
    }

    @Test func fromOneScreenOnlyTheChosenOnesShow() {
        #expect(ScreenChoice.toggling("one", connected: connected, shown: ["mac"], disabled: "") == "two")
    }
}
