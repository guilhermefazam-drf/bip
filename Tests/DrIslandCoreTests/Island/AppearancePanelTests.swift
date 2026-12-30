import Testing

@testable import DrIslandCore

@Suite struct AppearancePanelTests {
    @Test(arguments: 1...3) func everyControlIsThereOnce(columns: Int) {
        let controls = AppearancePanel.rows(columns: columns).flatMap { $0 }
        #expect(controls.count == AppearancePanel.Control.allCases.count)
        #expect(Set(controls) == Set(AppearancePanel.Control.allCases))
    }

    @Test(arguments: 1...3) func theButtonsEndTheLastRow(columns: Int) {
        #expect(AppearancePanel.rows(columns: columns).last?.suffix(3) == [.arrange, .restore, .settings])
    }

    @Test func oneColumnTakesMoreRowsThanTheOthers() {
        #expect(AppearancePanel.rows(columns: 1).count == 4)
        #expect(AppearancePanel.rows(columns: 2).count == 2)
        #expect(AppearancePanel.rows(columns: 3) == AppearancePanel.rows(columns: 2))
    }

    @Test func theHeightFollowsTheRowsTheDensityAndTheText() {
        for theme in [IslandTheme.classico, .neutro] {
            for density in IslandDensity.allCases {
                let m = IslandMetrics.forDensity(density, theme: theme), big = m.scaled(by: 1.4)
                #expect(AppearancePanel.rowHeight(m) >= 24)
                #expect(AppearancePanel.height(columns: 1, metrics: m) > AppearancePanel.height(columns: 2, metrics: m))
                #expect(AppearancePanel.height(columns: 2, metrics: big) > AppearancePanel.height(columns: 2, metrics: m))
                #expect(AppearancePanel.rowHeight(big) >= big.bodySize * 1.25)
            }
        }
    }
}
