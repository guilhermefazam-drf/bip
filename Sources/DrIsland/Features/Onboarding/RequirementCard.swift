import AppKit
import DrIslandCore
import SwiftUI

/// One connection: its state as a badge, the command that fixes it (copied, never run), its guide and, below, whatever
/// the service needs filled in.
struct RequirementCard<Extra: View>: View {
    let requirement: Requirement
    let symbol: String
    let help: () -> Void
    @ViewBuilder var extra: Extra
    @State private var copied = false

    private var ready: Bool { requirement.state == .ready }

    var body: some View {
        OnboardingCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: symbol)
                        .font(.title3)
                        .frame(width: 40, height: 40)
                        .background(Color.primary.opacity(0.07), in: .rect(cornerRadius: 10))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(requirement.service.title).font(.headline)
                        badge
                    }
                    Spacer()
                    Button("Ajuda", action: help).accessibilityLabel("Ajuda sobre \(requirement.service.title)")
                }
                if let command = requirement.command {
                    HStack {
                        Text(command).font(.callout.monospaced()).textSelection(.enabled)
                        Spacer()
                        Button(copied ? "Copiado" : "Copiar") {
                            NSPasteboard.general.clearContents()
                            NSPasteboard.general.setString(command, forType: .string)
                            copied = true
                        }
                        .accessibilityLabel("Copiar o comando \(command)")
                    }
                    .padding(8)
                    .background(Color.black.opacity(0.18), in: .rect(cornerRadius: 8))
                }
                extra
            }
        }
        .onChange(of: requirement.state) { _, _ in copied = false }
    }

    private var badge: some View {
        HStack(spacing: 5) {
            if requirement.state == .checking {
                ProgressView().controlSize(.mini)
            } else {
                Image(systemName: ready ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .foregroundStyle(ready ? .green : .orange)
                    .accessibilityHidden(true)
            }
            Text(requirement.message).font(.callout).foregroundStyle(.secondary)
        }
    }
}
