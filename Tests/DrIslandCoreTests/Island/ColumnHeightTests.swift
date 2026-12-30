import Testing

@testable import DrIslandCore

@Suite struct ColumnHeightTests {
    @Test func theWholeIslandStaysWithinItsShareOfTheScreen() {
        #expect(ColumnHeight.maximum(screen: 1000, chrome: 200) == 500)
    }

    @Test func shortContentIsSeenWholeAndTallContentStopsAtTheMaximum() {
        #expect(ColumnHeight.visible(natural: 300, screen: 1000, chrome: 200) == 300)
        #expect(ColumnHeight.visible(natural: 900, screen: 1000, chrome: 200) == 500)
        #expect(ColumnHeight.visible(natural: 900, screen: 600, chrome: 300) == ColumnHeight.minimum)
    }

    @Test func columnsKeepAMinimumOnAShortScreen() {
        #expect(ColumnHeight.maximum(screen: 600, chrome: 300) == ColumnHeight.minimum)
    }
}
