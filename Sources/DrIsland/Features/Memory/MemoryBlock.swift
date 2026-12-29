import DrIslandCore
import SwiftUI

/// The «Memória» card: the apps that weigh the most, each with its memory, its CPU, and buttons to pause and close it.
struct MemoryBlock: View {
    let store: MemoryStore
    let state: IslandState
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.islandPalette) private var palette

    private static let pressureTip =
        "Pressão da memória, segundo o macOS. Os processos do sistema que pedem administrador não aparecem."

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            CardHeader(title: "Memória", icon: "memorychip", source: .memory) {
                if let pressure = store.pressure {
                    Text(pressure.text)
                        .monospacedDigit()
                        .foregroundStyle(color(pressure.state))
                        .lineLimit(1)
                        .islandTip(Self.pressureTip, reads: .hint)
                }
            }
            if store.rows.isEmpty { ListNote(text: "A carregar…") }
            ForEach(Array(store.rows.enumerated()), id: \.element.id) { position, app in
                MemoryRow(
                    store: store, app: app,
                    confirming: Binding(
                        get: { state.confirmingMemory?.app == app.id ? state.confirmingMemory?.action : nil },
                        set: { state.confirmingMemory = $0.map { MemoryConfirmation(app: app.id, action: $0) } })
                )
                .rowMotion(position, of: store.rows.count)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .animation(RowMotion.list(reduceMotion: reduceMotion), value: store.rows.map(\.id))
        .blockCard()
        .onHover { store.holdsRows = $0 }
        // Forgotten after a few seconds, so an old «Fechar?» is not there for a stray click later.
        .task(id: state.confirmingMemory) {
            guard state.confirmingMemory != nil, !DemoData.isOn else { return }
            try? await Task.sleep(for: .seconds(5))
            if !Task.isCancelled { state.confirmingMemory = nil }
        }
    }

    private func color(_ pressure: MemoryPressure.State) -> Color {
        switch pressure {
        case .normal: Color(palette.textSecondary)
        case .high: Color(palette.amber)
        case .critical: Color(palette.red)
        }
    }

    static func contentHeight(_ store: MemoryStore, metrics m: IslandMetrics) -> CGFloat {
        CGFloat(m.cardHeader) + CGFloat(max(store.rows.count, 1)) * CGFloat(m.rowHeight)
    }
}
