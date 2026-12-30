import Foundation
import Testing

@testable import DrIslandCore

@Suite struct HelpDocumentTests {
    @Test func readsHeadingsParagraphsListsAndCode() {
        let document = HelpDocument(markdown: "# Título\n\numa linha\ne outra\n- ponto\n```bash\ngh auth login\n```\n")
        #expect(
            document.blocks == [
                .heading(1, "Título"), .paragraph("uma linha e outra"), .item("ponto"), .code("gh auth login"),
            ])
    }

    @Test(arguments: ["github", "claude", "jira"])
    func everyServiceHasAGuide(name: String) throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../../docs/help")
        let text = try String(contentsOf: root.appendingPathComponent("\(name).md"), encoding: .utf8)
        #expect(HelpDocument(markdown: text).blocks.count > 3)
    }
}
