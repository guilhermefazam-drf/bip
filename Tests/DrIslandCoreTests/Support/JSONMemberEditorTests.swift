import Foundation
import Testing

@testable import DrIslandCore

@Suite struct JSONMemberEditorTests {
    private let file = """
        {
          "model": "opus",
          "env": {"model": "x}{", "a": "\\"é\\\\"},
          "list": [1, {"k": "]"}],
          "n": -1.5e3
        }

        """

    @Test func readsOnlyTopLevelMembers() {
        #expect(JSONMemberEditor.value(of: "model", in: file) == "\"opus\"")
        #expect(JSONMemberEditor.value(of: "n", in: file) == "-1.5e3")
        #expect(JSONMemberEditor.value(of: "k", in: file) == nil)
    }

    @Test func replacesAValueAndNothingElse() {
        #expect(
            JSONMemberEditor.setting("model", to: "\"sonnet\"", in: file)
                == file.replacingOccurrences(of: "\"opus\"", with: "\"sonnet\""))
    }

    @Test func addsAfterTheLastMemberWithItsIndentation() throws {
        let added = try #require(JSONMemberEditor.setting("statusLine", to: "{}", in: file))
        #expect(added == file.replacingOccurrences(of: "-1.5e3\n", with: "-1.5e3,\n  \"statusLine\": {}\n"))
        #expect(JSONMemberEditor.removing("statusLine", from: added) == file)
    }

    @Test(arguments: ["{}", "{\n}", "{\"a\":1}", "  { \"a\" : 1 } "])
    func addingThenRemovingGivesTheSameText(_ object: String) throws {
        let added = try #require(JSONMemberEditor.setting("s", to: "\"x\"", in: object))
        #expect((try? JSONSerialization.jsonObject(with: Data(added.utf8))) != nil)
        #expect(JSONMemberEditor.removing("s", from: added) == object)
    }

    @Test(arguments: ["model", "env", "list", "n"])
    func removingAnyMemberLeavesValidJSON(_ key: String) throws {
        let removed = try #require(JSONMemberEditor.removing(key, from: file))
        let object = try #require(try JSONSerialization.jsonObject(with: Data(removed.utf8)) as? [String: Any])
        #expect(object.count == 3 && object[key] == nil)
    }

    @Test(arguments: ["", "[]", "{", "{\"a\"}", "{\"a\":}", "nope"])
    func notAnObject(_ text: String) {
        #expect(JSONMemberEditor.setting("s", to: "1", in: text) == nil)
        #expect(JSONMemberEditor.removing("s", from: text) == nil)
    }
}
