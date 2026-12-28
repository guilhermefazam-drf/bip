import Testing

@testable import DrIslandCore

@Suite struct HoverIntentTests {
    @Test func arrivingReactsOnceAndMovingInsideDoesNotRestartTheWait() {
        var intent = HoverIntent()
        #expect(intent.pointer(inside: true, delay: 0.1) == .notice(openAfter: 0.1))
        #expect(intent.pointer(inside: true, delay: 0.1) == .nothing)
    }

    @Test func leavingForgets() {
        var intent = HoverIntent()
        _ = intent.pointer(inside: true, delay: 0.1)
        #expect(intent.pointer(inside: false, delay: 0.1) == .forget)
        #expect(intent.pointer(inside: false, delay: 0.1) == .nothing)
    }

    @Test func withoutAWaitItOpensAtOnce() {
        var intent = HoverIntent()
        #expect(intent.pointer(inside: true, delay: 0) == .open)
    }

    @Test func fiveArrivalsInARowEachCount() {
        var intent = HoverIntent()
        for _ in 1...5 {
            #expect(intent.pointer(inside: true, delay: 0.2) == .notice(openAfter: 0.2))
            #expect(intent.pointer(inside: false, delay: 0.2) == .forget)
        }
    }
}
