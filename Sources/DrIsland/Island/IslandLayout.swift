import DrIslandCore
import SwiftUI

enum IslandLayout {
    /// Spare room around the island so the springs can overshoot without being clipped by the panel.
    static let overshootX: CGFloat = 24
    static let overshootY: CGFloat = 28
    static let maxPullRequestRows = 4
    static let maxJiraRows = 4
    static let maxPeekRows = 4
    /// The mini island: small enough not to cover the menu bar around the notch.
    static let peekWidth: CGFloat = 320
    /// The notice inside the open island, which has room for most titles.
    static let noticeWidth: CGFloat = 420
    static let peekRowHeight: CGFloat = 22
    /// The launch splash row: BIP, with the «by» Doutor Finanças signature in the corner, taller than an alert row.
    static let splashRowHeight: CGFloat = 76
    /// The mini island while it shows the splash: wider than for alerts.
    static let splashPeekWidth: CGFloat = 400
    /// Rows shown per section after "+N mais" (anything beyond is summarised).
    static let expandedRowLimit = 8
    static let prHeaderHeight: CGFloat = 26

    // The «Gestão» page: header strip, the cards (title, conclusion, chart) and the gaps between.
    static func managementHeader(_ m: IslandMetrics) -> CGFloat { m.room(24) }
    /// A «Gestão» card's conclusion: the big sentence and the detail line under it.
    static func managementHeadline(_ m: IslandMetrics) -> CGFloat { m.room(36) }
    /// The plot of a «Gestão» card.
    static func managementChart(_ m: IslandMetrics) -> CGFloat { m.room(m.rowHasMeta ? 124 : 100) }
    /// A report card's content (header and list, which scrolls inside), under the charts.
    /// The row of copy buttons under the charts.
    static func managementActions(_ m: IslandMetrics) -> CGFloat { m.room(24) }
    static func managementCardContent(_ m: IslandMetrics) -> CGFloat {
        CGFloat(m.cardHeader) + 8 + managementHeadline(m) + 8 + managementChart(m)
    }
    /// The list under an insight card's conclusion: three lines.
    static func managementInsightList(_ m: IslandMetrics) -> CGFloat { m.room(m.rowHasMeta ? 62 : 52) }
    static func managementInsightContent(_ m: IslandMetrics) -> CGFloat {
        CGFloat(m.cardHeader) + 8 + managementHeadline(m) + 8 + managementInsightList(m)
    }
    /// The chart cards, the seven insight cards and the row of buttons. Three columns: charts 2×2, insights four to a row.
    /// Two: charts 2×2, insights two to a row. Narrow: one under the other.
    static func managementGrid(columns: Int, metrics m: IslandMetrics) -> CGFloat {
        let charts: CGFloat = columns >= 2 ? 2 : 4
        let insights: CGFloat = columns >= 3 ? 2 : columns == 2 ? 4 : 7
        return charts * CGFloat(m.card(Double(managementCardContent(m))))
            + insights * CGFloat(m.card(Double(managementInsightContent(m)))) + (charts + insights) * CGFloat(m.cardGap)
            + managementActions(m)
    }

    // Content heights of the blocks; a block drawn on a card adds the density's card padding on each side.
    /// The Claude card's bar gauge under its header: the big percentage, the bar and the week row.
    static func claudeBarBody(_ m: IslandMetrics) -> CGFloat { m.room(76) }
    /// The "esgota às" chip and its spacing.
    static func forecastExtra(_ m: IslandMetrics) -> CGFloat { m.room(19) + 8 }
    static func costTileHeight(_ m: IslandMetrics) -> CGFloat { m.room(38) }
    static func costExtra(_ m: IslandMetrics) -> CGFloat { 8 + costTileHeight(m) }
    static func historyContent(_ m: IslandMetrics) -> CGFloat { m.room(42) }

    static func baseHeight(_ metrics: NotchMetrics) -> CGFloat { metrics.height + 116 }
    /// The room the panel keeps for the widest island: the widest layout, and more on a screen that has it, for bigger text.
    static func panelSize(_ metrics: NotchMetrics, screenWidth: CGFloat) -> CGSize {
        let widest = CGFloat(IslandLayoutConfig.maxWidth), biggest = widest * CGFloat(IslandTextScale.range.upperBound / 100)
        return CGSize(
            width: max(widest, min(biggest, availableWidth(screenWidth))) + 2 * overshootX, height: maxHeight(metrics) + overshootY)
    }
    /// How wide bigger text may make the island: the screen less a margin on each side.
    static func availableWidth(_ screenWidth: CGFloat) -> CGFloat { screenWidth - 40 }

    /// The tallest island possible: every block in a single column, the lists fully expanded. Uses the roomiest
    /// density, so the panel is big enough for any.
    static func maxHeight(_ metrics: NotchMetrics) -> CGFloat {
        let m = IslandMetrics.forDensity(.regular)
        func card(_ content: CGFloat) -> CGFloat { CGFloat(m.card(Double(content))) }
        let prRowHeight = CGFloat(m.rowHeight), sectionSpacing = CGFloat(m.sectionSpacing)
        let claude = card(CGFloat(m.cardHeader) + 8 + max(claudeBarBody(m) + forecastExtra(m), CGFloat(m.ringSize)) + costExtra(m))
        let blocks =
            claude + card(FocusBlock.contentHeight(m)) + card(MusicBlock.maxContentHeight(m)) + card(UsageHistoryChart.contentHeight(m))
            + CGFloat(m.footerRowHeight)  // the footer row with the shortcuts
            + card(BriefingBlock.contentHeight(rows: BriefingBlock.maxRows, metrics: m)) + card(TimelineBlock.contentHeight(m))
        let lists = 4 * (prHeaderHeight + CGFloat(expandedRowLimit + 2) * prRowHeight)
        // Bento adds up to two rows of numbers (one column: a 2 × 2 grid).
        let bento = 2 * card(KPITile.contentHeight(m)) + 3 * sectionSpacing
        return metrics.height + 6 + 10 + blocks + lists + bento + 12 * sectionSpacing
    }
}
