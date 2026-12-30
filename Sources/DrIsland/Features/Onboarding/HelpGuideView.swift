import AppKit
import DrIslandCore
import SwiftUI

/// A connection's guide, shipped inside the app so it opens without a network or a GitHub session.
struct HelpGuideView: View {
    let service: Requirement.Service
    let close: () -> Void

    private var document: HelpDocument {
        let url = Bundle.main.url(forResource: service.rawValue, withExtension: "md", subdirectory: "help")
        let text = url.flatMap { try? String(contentsOf: $0, encoding: .utf8) }
        return HelpDocument(markdown: text ?? "Este guia não está disponível nesta cópia da app.")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button(action: close) { Label("Voltar", systemImage: "chevron.left") }
            ForEach(Array(document.blocks.enumerated()), id: \.offset) { _, block in view(block) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func view(_ block: HelpDocument.Block) -> some View {
        switch block {
        case .heading(let level, let text):
            Text(inline(text)).font(level == 1 ? .title2.bold() : .headline).padding(.top, 6)
                .accessibilityAddTraits(.isHeader)
        case .paragraph(let text): Text(inline(text))
        case .item(let text):
            HStack(alignment: .firstTextBaseline) {
                Text("•").accessibilityHidden(true)
                Text(inline(text))
            }
        case .code(let code):
            HStack {
                Text(code).font(.body.monospaced()).textSelection(.enabled)
                Spacer()
                Button("Copiar") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(code, forType: .string)
                }
                .accessibilityLabel("Copiar \(code)")
            }
            .padding(8)
            .background(.quaternary, in: .rect(cornerRadius: 6))
        }
    }

    private func inline(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text)) ?? AttributedString(text)
    }
}
