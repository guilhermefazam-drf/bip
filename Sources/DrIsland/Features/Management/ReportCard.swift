import AppKit
import DrIslandCore
import SwiftUI

/// A report card under the charts: its title, «Copiar» for the text to paste into Slack, and a list that scrolls inside.
struct ReportCard<Content: View>: View {
    let title: String
    let icon: String
    /// What «Copiar» puts on the clipboard; nil while there is nothing to report.
    let text: String?
    @ViewBuilder var content: Content
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics
    @Environment(\.reportHeight) private var height
    @State private var copied = false

    var body: some View {
        let inner = height ?? IslandLayout.managementReportContent(metrics)
        VStack(alignment: .leading, spacing: 8) {
            CardHeader(title: title, icon: icon, source: .sprint) {
                if let text {
                    Button {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(text, forType: .string)
                        copied = true
                    } label: {
                        Pill(copied ? "Copiado" : "Copiar", Color(copied ? palette.green : palette.accent))
                    }
                    .buttonStyle(.islandPress)
                    .accessibilityLabel(copied ? "Copiado" : "Copiar como texto")
                }
            }
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 10) { content }.frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(maxWidth: .infinity, minHeight: inner, maxHeight: inner, alignment: .topLeading)
        .blockCard()
        .task(id: copied) {
            guard copied else { return }
            try? await Task.sleep(for: .seconds(2))
            copied = false
        }
        .onChange(of: text) { copied = false }
    }
}

private struct ReportHeightKey: EnvironmentKey { static let defaultValue: CGFloat? = nil }

extension EnvironmentValues {
    /// A taller report card than the usual one (nil = `IslandLayout.managementReportContent`).
    var reportHeight: CGFloat? {
        get { self[ReportHeightKey.self] }
        set { self[ReportHeightKey.self] = newValue }
    }
}

/// One titled list of a report, «nada» when it is empty.
struct ReportSection<Content: View>: View {
    let title: String
    let isEmpty: Bool
    @ViewBuilder var content: Content
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: CGFloat(metrics.metaSize), weight: .semibold)).foregroundStyle(Color(palette.textSecondary))
                .accessibilityAddTraits(.isHeader)
            if isEmpty {
                Text("nada").font(.system(size: CGFloat(metrics.bodySize))).foregroundStyle(Color(palette.textTertiary))
            } else {
                content
            }
        }
    }
}

/// A task in a report: key, title and, when it is listed for how long it waited, its status and days.
struct ReportTaskRow: View {
    let item: SprintDigest.Item
    /// The dot before it, for the lists where colour means something.
    var tone: Color?
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        HStack(spacing: 8) {
            if let tone { Circle().fill(tone).frame(width: 6, height: 6) }
            Text(item.key).font(.system(size: CGFloat(metrics.metaSize), weight: .medium, design: .monospaced))
                .foregroundStyle(Color(palette.textTertiary))
            Text(item.summary).font(.system(size: CGFloat(metrics.bodySize))).foregroundStyle(Color(palette.text))
                .lineLimit(1).help(item.summary)
            Spacer(minLength: 4)
            if let days = item.days {
                // The status is in the tip: three of these cards sit side by side.
                Text("\(Int(days.rounded())) d")
                    .font(.system(size: CGFloat(metrics.metaSize)).monospacedDigit())
                    .foregroundStyle(Color(palette.textSecondary))
                    .lineLimit(1).fixedSize().help(item.statusName)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
