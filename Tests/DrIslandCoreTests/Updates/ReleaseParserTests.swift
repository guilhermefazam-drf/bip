import Foundation
import Testing

@testable import DrIslandCore

@Suite struct ReleaseParserTests {
    private func parse(_ json: String) throws -> Release? { try ReleaseParser.parse(Data(json.utf8)) }

    @Test func readsAPublishedRelease() throws {
        let release = try #require(try parse(#"{"tag_name":"v1.5.0","draft":false,"prerelease":false,"name":"x"}"#))
        #expect(release.tag == "v1.5.0" && release.number == "1.5.0")
        #expect(release.version == AppVersion("1.5"))
    }

    /// Built here from the tag, never read from the answer.
    @Test func thePageIsBuiltFromTheTag() throws {
        let release = try #require(try parse(#"{"tag_name":"v1.5.0","html_url":"https://evil.example/x"}"#))
        #expect(release.page.absoluteString == "https://github.com/guilhermefazam-drf/dr-island/releases/tag/v1.5.0")
    }

    @Test(arguments: [#""draft":true"#, #""prerelease":true"#])
    func draftsAndPreReleasesDoNotCount(_ flag: String) throws {
        #expect(try parse(#"{"tag_name":"v9.0.0",\#(flag)}"#) == nil)
    }

    @Test(arguments: [#"{"tag_name":"latest"}"#, #"{"tag_name":"v1.0/../../x"}"#, #"{"name":"x"}"#, "[]", "<html>", ""])
    func anythingElseIsAnInvalidAnswer(_ json: String) {
        #expect(throws: UpdateError.invalidResponse) { try parse(json) }
    }
}
