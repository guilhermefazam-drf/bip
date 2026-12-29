import Testing

@testable import DrIslandCore

@Suite struct PeekOrderTests {
    private func change(_ kind: PRChange.Kind, pr: String = "a") -> PRChange {
        PRChange(prID: pr, ref: "#1", title: "t", kind: kind)
    }

    @Test func theCIResultComesBeforeTheChangesAskedOnTheSamePR() {
        let shown = PeekRoute.merge([change(.changesRequested)], [change(.ciPassed)], limit: 4)
        #expect(shown.map(\.kind) == [.ciPassed, .changesRequested])
        let rabbit = PeekRoute.merge([change(.codeRabbit)], [change(.ciFailed)], limit: 4)
        #expect(rabbit.map(\.kind) == [.ciFailed, .codeRabbit])
    }

    @Test func anotherPRKeepsTheOrderOfArrival() {
        let shown = PeekRoute.merge([change(.changesRequested)], [change(.ciPassed, pr: "b")], limit: 4)
        #expect(shown.map(\.kind) == [.changesRequested, .ciPassed])
    }
}
