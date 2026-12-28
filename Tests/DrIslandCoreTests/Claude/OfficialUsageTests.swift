import Foundation
import Testing

@testable import DrIslandCore

@Suite struct OfficialUsageTests {
    private func parse(_ json: String) -> OfficialUsage? { OfficialUsage.parse(Data(json.utf8)) }

    @Test func readsBothWindows() throws {
        let usage = try #require(
            parse(
                #"{"five_hour":{"used_percentage":23.5,"resets_at":1798500000},"seven_day":{"used_percentage":41,"resets_at":1798900000},"received_at":1798490042}"#
            ))
        #expect(usage.session == UsageWindow(utilization: 23.5, resetsAt: Date(timeIntervalSince1970: 1_798_500_000)))
        #expect(usage.weekly?.utilization == 41)
        #expect(usage.receivedAt == Date(timeIntervalSince1970: 1_798_490_042))
    }

    @Test func oneWindowIsEnough() {
        let usage = parse(#"{"seven_day":{"used_percentage":10},"received_at":1}"#)
        #expect(usage?.session == nil && usage?.weekly?.utilization == 10 && usage?.weekly?.resetsAt == nil)
    }

    @Test(arguments: [
        "", "{", "[]", #"{"received_at":1}"#, #"{"five_hour":{"used_percentage":5}}"#,
        #"{"five_hour":{"used_percentage":-1},"received_at":1}"#, #"{"five_hour":{"used_percentage":"5"},"received_at":1}"#,
    ])
    func anythingElseIsNothing(_ json: String) { #expect(parse(json) == nil) }
}
