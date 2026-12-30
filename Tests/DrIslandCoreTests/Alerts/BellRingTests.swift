import DrIslandCore
import Testing

@Suite struct BellRingTests {
    private func rings(_ before: (unread: Int, open: Bool), _ after: (unread: Int, open: Bool), reduceMotion: Bool = false) -> Bool {
        BellRing.rings(
            from: BellRing.seen(unread: before.unread, open: before.open), to: BellRing.seen(unread: after.unread, open: after.open),
            reduceMotion: reduceMotion)
    }

    @Test func ringsWhenTheIslandOpensWithUnreadAlerts() {
        #expect(rings((2, false), (2, true)))
        #expect(!rings((0, false), (0, true)))
    }

    @Test func ringsWhenAnAlertArrivesInTheOpenIsland() {
        #expect(rings((0, true), (1, true)))
        #expect(rings((1, true), (2, true)))
    }

    @Test func staysStillWhenNothingNewIsUnread() {
        #expect(!rings((2, true), (2, true)))
        #expect(!rings((2, true), (0, true)))  // the list was read
        #expect(!rings((2, true), (2, false)))  // the island closed
    }

    @Test func staysStillWhileTheIslandIsClosed() {
        #expect(!rings((1, false), (2, false)))
    }

    @Test func neverRingsWithReducedMotion() {
        #expect(!rings((0, false), (3, true), reduceMotion: true))
        #expect(!rings((1, true), (2, true), reduceMotion: true))
    }
}
