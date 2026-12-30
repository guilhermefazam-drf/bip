import AppKit
import DrIslandCore
import SwiftUI

/// The two texts the team takes to its meetings, each one click from the clipboard: the daily and the sprint's closing.
struct ManagementCopyButtons: View {
    let store: ManagementStore
    @Environment(\.islandContentHidden) private var contentHidden

    var body: some View {
        let snapshot = store.shownSnapshot
        let unit = store.effectiveUnit
        let name = snapshot?.sprint.name ?? ""
        let daily = snapshot.flatMap { snapshot in
            snapshot.sprint.state == "closed"
                ? nil : SprintReportText.daily(SprintDigest.daily(snapshot, now: Date(), calendar: .current), sprint: name)
        }
        // Only once the bugs are read: the text must not leave them out.
        let bugs = store.side.sprintBugs.flatMap { $0.sprintID == snapshot?.sprint.id ? $0.records : nil }
        let closing = snapshot.flatMap { snapshot in
            bugs.map { bugs in
                SprintReportText.closing(
                    SprintDigest.closing(snapshot, unit: unit, bugs: bugs, now: Date(), calendar: .current), unit: unit,
                    sprint: name)
            }
        }
        HStack(spacing: 8) {
            CopyButton(
                title: "Copiar daily", text: daily,
                hint: snapshot?.sprint.state == "closed" ? "Sprint fechada: a daily é da sprint ativa" : "A ler a sprint…")
            CopyButton(title: "Copiar fecho", text: closing, hint: "A ler a sprint e os bugs…")
            Spacer(minLength: 0)
        }
        .frame(height: IslandLayout.managementActions(metrics))
        // Again each time the page is shown: the store keeps what it read for a few minutes.
        .task(id: "\(snapshot?.sprint.id ?? 0) \(contentHidden)") { if !contentHidden { store.loadClosingBugs() } }
    }

    @Environment(\.islandMetrics) private var metrics
}

/// Puts `text` on the clipboard; dimmed while there is none, with `hint` saying why.
private struct CopyButton: View {
    let title: String
    let text: String?
    let hint: String
    @Environment(\.islandPalette) private var palette
    @State private var copied = false

    var body: some View {
        Button {
            guard let text else { return }
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
            copied = true
        } label: {
            Pill(copied ? "Copiado" : title, Color(copied ? palette.green : text == nil ? palette.neutral : palette.accent))
        }
        .buttonStyle(.islandPress)
        .disabled(text == nil)
        .help(text == nil ? hint : "Copia o texto, pronto a colar no Slack")
        .task(id: copied) {
            guard copied else { return }
            try? await Task.sleep(for: .seconds(2))
            copied = false
        }
        .onChange(of: text) { copied = false }
    }
}
