import Testing

@testable import DrIslandCore

@Suite struct AlertRoutingTests {
    private let changes = [
        PRChange(prID: "1", ref: "#1", title: "a", kind: .ciFailed),
        PRChange(prID: "2", ref: "#2", title: "b", kind: .merged),
        PRChange(prID: "3", ref: "#3", title: "c", kind: .newComment),
    ]

    @Test func withOneProfileWhatIsWrittenIsWhatIsAnnounced() {
        let result = AlertRouting.split(changes, active: { $0 != .merged }, others: [])
        #expect(result.announce == result.record)
        #expect(result.announce.map(\.prID) == ["1", "3"])
    }

    @Test func offHereButOnElsewhereIsOnlyWritten() {
        let result = AlertRouting.split(changes, active: { $0 == .ciFailed }, others: [{ $0 == .merged }])
        #expect(result.announce.map(\.prID) == ["1"])
        #expect(result.record.map(\.prID) == ["1", "2"])
    }
}
