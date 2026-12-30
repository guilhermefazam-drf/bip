import DrIslandCore
import SwiftUI

/// The frame every «Gestão» card shares: the island's card, one fixed height so a row lines up, the header on top, the
/// card's conclusion under it and then the chart. Without a conclusion its room stays empty, so nothing jumps.
struct ManagementCardFrame<Accessory: View, Content: View>: View {
    let title: String
    let icon: String
    let headline: SprintHeadline?
    /// The content's height; nil = a chart card's.
    var height: CGFloat?
    @ViewBuilder var accessory: Accessory
    @ViewBuilder var content: Content
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    init(
        title: String, icon: String, headline: SprintHeadline?, height: CGFloat? = nil,
        @ViewBuilder accessory: () -> Accessory = { EmptyView() },
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.icon = icon
        self.headline = headline
        self.height = height
        self.accessory = accessory()
        self.content = content()
    }

    private var inner: CGFloat { height ?? IslandLayout.managementCardContent(metrics) }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            CardHeader(title: title, icon: icon, source: .sprint) { accessory }
            conclusion
            content
        }
        .frame(maxWidth: .infinity, minHeight: inner, maxHeight: inner, alignment: .topLeading)
        .blockCard()
    }

    private var conclusion: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let headline {
                Text(headline.title)
                    .font(.system(size: CGFloat(metrics.type(19)), weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(color(headline.tone))
                    .minimumScaleFactor(0.7)
                Text(headline.detail)
                    .font(.system(size: CGFloat(metrics.metaSize)).monospacedDigit())
                    .foregroundStyle(Color(palette.textSecondary))
                    .help(headline.detail)
            }
        }
        .lineLimit(1)
        .frame(height: IslandLayout.managementHeadline(metrics), alignment: .topLeading)
        .accessibilityElement(children: .combine)
    }

    private func color(_ tone: SprintHeadline.Tone) -> Color {
        switch tone {
        case .neutral: Color(palette.text)
        case .good: Color(palette.green)
        case .warning: Color(palette.amber)
        case .critical: Color(palette.red)
        }
    }
}
