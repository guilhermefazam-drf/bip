import Testing

@testable import DrIslandCore

@Suite struct FooterPlacementTests {
    @Test func thePlayerSitsInTheMiddleWhenBothEndsLeaveRoom() {
        #expect(FooterPlacement.playerX(width: 600, leading: 180, player: 100, trailing: 180, gap: 8) == 250)
    }

    @Test func aLongEndPushesThePlayerAside() {
        #expect(FooterPlacement.playerX(width: 600, leading: 300, player: 100, trailing: 180, gap: 8) == 308)
        #expect(FooterPlacement.playerX(width: 600, leading: 180, player: 100, trailing: 300, gap: 8) == 192)
    }

    @Test func withNoRoomLeftThePlayerStillStartsAfterTheShortcuts() {
        #expect(FooterPlacement.playerX(width: 300, leading: 180, player: 100, trailing: 180, gap: 8) == 188)
    }

    @Test func theRowNeedsItsPartsAndTheGapsBetweenThem() {
        #expect(FooterPlacement.width(leading: 180, player: 100, trailing: 180, gap: 8) == 476)
        #expect(FooterPlacement.width(leading: 0, player: 100, trailing: 180, gap: 8) == 288)
        #expect(FooterPlacement.width(leading: 0, player: 0, trailing: 0, gap: 8) == 0)
    }
}
