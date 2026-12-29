import DrIslandCore
import SwiftUI

/// One app: how much it takes, and its buttons. While it is asked about, changing or failed, that takes the numbers' place.
struct MemoryRow: View {
    let store: MemoryStore
    let app: MemoryApp
    /// The action that waits for a second click.
    @Binding var confirming: MemoryAction?
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        // No spacing of its own: the names need every point of a narrow column.
        HStack(spacing: 0) {
            StateDot(color: dot).padding(.trailing, 8)
            Text(app.title)
                .font(.system(size: CGFloat(metrics.bodySize), weight: .medium))
                .foregroundStyle(Color(app.isPaused || app.protection == .all ? palette.textSecondary : palette.text))
                .lineLimit(1).truncationMode(.tail)
                .islandTip(tip, reads: .hint)
            Spacer(minLength: 8)
            if let action = store.pending[app.id] {
                HStack(spacing: 5) {
                    ProgressView().controlSize(.mini)
                    meta(action.progress)
                }
                .fixedSize()
                .accessibilityElement(children: .combine)
            } else if let error = store.errors[app.id] {
                HStack(spacing: 2) {
                    meta(error, color: palette.red).lineLimit(1).truncationMode(.tail).islandTip(error, reads: .nothing)
                    RowIconButton(symbol: "xmark", help: "Fechar o erro") { store.dismissError(app.id) }
                }
            } else if let action = confirming, let question = app.question(for: action) {
                ConfirmPill(question: question, spoken: "\(action.title.lowercased()) \(app.title)") {
                    confirming = nil
                    store.perform(action, on: app)
                } cancel: {
                    confirming = nil
                }
            } else {
                numbers.padding(.trailing, 4)
                buttons
            }
        }
        .modifier(ListRowFrame(tint: nil, mark: nil))
    }

    private var numbers: some View {
        HStack(spacing: 6) {
            meta(MemoryText.size(app.footprint), color: palette.text)
                .frame(minWidth: metrics.type(44), alignment: .trailing)
            meta(app.pausedText ?? MemoryText.cpu(app.cpu), color: cpuColor)
                .frame(minWidth: metrics.type(66), alignment: .trailing)
                .accessibilityLabel(
                    app.isPaused
                        ? "em pausa: \(app.pausedCount) de \(app.processes.count)"
                        : cores ?? "")
        }
        .fixedSize()
    }

    /// Room for both even when there is only one or none, so the numbers of every row are in line.
    private var buttons: some View {
        HStack(spacing: 0) {
            ForEach(app.actions, id: \.self) { action in
                RowIconButton(symbol: symbol(action), help: "\(action.title) \(app.name)") {
                    if app.question(for: action) != nil { confirming = action } else { store.perform(action, on: app) }
                }
            }
        }
        .frame(width: 2 * RowIconButton.size(metrics), alignment: .trailing)
    }

    private func meta(_ text: String, color: ThemeColor? = nil) -> some View {
        Text(text)
            .font(.system(size: CGFloat(metrics.metaSize)).monospacedDigit())
            .foregroundStyle(Color(color ?? palette.textSecondary))
    }

    private var dot: Color? {
        switch app.tone {
        case .paused: nil
        case .calm: Color(palette.green)
        case .busy: Color(palette.amber)
        case .heavy: Color(palette.red)
        }
    }

    private var cpuColor: ThemeColor {
        switch app.tone {
        case .busy: palette.amber
        case .heavy: palette.red
        case .calm, .paused: palette.textSecondary
        }
    }

    private func symbol(_ action: MemoryAction) -> String {
        switch action {
        case .pause: "pause.fill"
        case .resume: "play.fill"
        case .close: "xmark"
        }
    }

    private var cores: String? { MemoryText.cores(app.cpu, of: ProcessInfo.processInfo.processorCount) }

    private var tip: String {
        let processes = "\(app.name) · " + (app.processes.count == 1 ? "1 processo" : "\(app.processes.count) processos")
        // Past 100 % is common: the percentage is of one core.
        let count = app.isPaused ? processes : [processes, cores].compactMap { $0 }.joined(separator: " · ")
        if app.protection == .all { return "\(count) · faz parte do macOS ou do Dr Island: só para ver" }
        if app.isPaused, app.pausedCount < app.processes.count { return "\(count), \(app.pausedCount) em pausa" }
        if app.isPaused { return "\(count) · em pausa não responde nem gasta processador, mas a memória só volta ao fechar" }
        if app.protection == .pause { return "\(count) · lê o rato ou o teclado: pausar podia prender o cursor" }
        return app.holdsContainers ? "\(count) · os containers param com ela" : count
    }
}
