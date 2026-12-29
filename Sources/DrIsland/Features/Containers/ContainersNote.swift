import DrIslandCore
import SwiftUI

/// The containers card's row when there is no list to show: what is missing, and the way to fix it.
struct ContainersNote: View {
    let store: ContainersStore
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        switch store.status {
        case .loading: ListNote(text: "A carregar…")
        case .ready: ListNote(text: "Sem containers")
        case .failed(let message): ListNote(text: message)
        case .stopped, .notInstalled:
            if store.isOpening {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.mini)
                    ListNote(text: "A abrir o \(store.runtime.title)…")
                }
            } else if store.runtimeApp != nil {
                openRow
            } else if let command = store.runtime.startCommand {
                ListNote(text: "\(store.runtime.title) parado · \(command)", action: .copy(command))
            } else {
                ListNote(text: missingText, action: .settings(.containers))
            }
        }
    }

    /// Nothing to open: the page where the app is chosen is the way out.
    private var missingText: String {
        if store.status == .notInstalled { return "Docker não encontrado · escolher a app" }
        return store.runtime.bundleID == nil
            ? "\(store.runtime.title) parado · escolher a app" : "\(store.runtime.title) não instalado · escolher outra app"
    }

    private var openRow: some View {
        HStack(spacing: 8) {
            Circle().fill(Color(palette.textTertiary)).frame(width: 7, height: 7).accessibilityHidden(true)
            Text("\(store.runtime.title) parado")
                .font(.system(size: CGFloat(metrics.bodySize))).foregroundStyle(Color(palette.textSecondary)).lineLimit(1)
            Spacer(minLength: 6)
            Button {
                store.openRuntime()
            } label: {
                Label("Abrir", systemImage: "play.fill")
                    .font(.system(size: CGFloat(metrics.metaSize), weight: .semibold))
                    .foregroundStyle(Color(palette.base.last!))
                    .padding(.horizontal, 10)
                    .frame(height: metrics.room(18))
                    .background(Capsule().fill(Color(palette.text)))
                    .contentShape(Capsule())
            }
            .buttonStyle(.islandPress)
            .pointingHandCursor()
            .islandTip("Abrir o \(store.runtime.title)")
        }
        .frame(height: CGFloat(metrics.rowHeight))
    }
}
