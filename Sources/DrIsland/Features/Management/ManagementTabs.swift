import SwiftUI

/// The row under the page's header that switches between the charts and the reports.
struct ManagementTabs: View {
    let store: ManagementStore
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        HStack(spacing: 0) {
            SegmentedTabs(
                tabs: ManagementTab.allCases.map { SegmentedTabs.Tab(id: $0.rawValue, title: $0.title) },
                selection: Binding(get: { store.tab.rawValue }, set: { store.tab = ManagementTab(rawValue: $0) ?? .sprint }))
            Spacer(minLength: 0)
        }
        .frame(height: IslandLayout.managementHeader(metrics))
    }
}
