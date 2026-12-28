import AppKit
import Testing

@testable import DrIslandCore

@Suite struct ListKeyColumnTests {
    @Test func widthIsTheKeysCharactersInWholePoints() {
        // 1266/2048 of the type size for each character: 8 × 11.5 × 0.61816 = 56.87.
        #expect(ListKeyColumn.width(characters: 8, size: 11.5) == 57)
        #expect(ListKeyColumn.width(characters: 5, size: 10.5) == 33)
    }

    @Test func widthGrowsWithTheTextSize() {
        #expect(ListKeyColumn.width(characters: 8, size: 11.5 * 1.4) == 80)
    }

    @Test(arguments: [(0, 11.5), (-3, 11.5), (8, 0), (8, -2), (8, Double.nan), (8, Double.infinity)])
    func nothingToMeasureTakesNoRoom(characters: Int, size: Double) {
        #expect(ListKeyColumn.width(characters: characters, size: size) == 0)
    }

    @Test func longestCountsCharacters() {
        #expect(ListKeyColumn.longest(["TEP-52", "#2595", "SUPORTE-1"]) == 9)
        #expect(ListKeyColumn.longest([String]()) == 0)
    }

    /// The app never asks for the font (AppKit once answered with none, and measuring with it ended the app), so this
    /// is what notices if a new macOS changes its characters' width.
    @Test(arguments: [9.0, 10.5, 11.5, 16.1, 23], [NSFont.Weight.medium, .semibold])
    func theAdvanceMatchesTheSystemFont(size: Double, weight: NSFont.Weight) {
        let font = NSFont.monospacedSystemFont(ofSize: size, weight: weight)
        let measured = ("0" as NSString).size(withAttributes: [.font: font]).width
        #expect(abs(measured - size * ListKeyColumn.advance) < 0.001)
    }
}
