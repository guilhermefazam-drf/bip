import Foundation
import Testing

@testable import DrIslandCore

@Suite struct AgentSessionParserTests {
    private func parse(_ json: String) throws -> [AgentSession] { try AgentSessionParser.parse(Data(json.utf8)) }

    private func one(_ fields: String) throws -> AgentSession? {
        try parse(#"[{"pid":10,"id":"ab12","cwd":"/x/shop","startedAt":1000,"# + fields + "}]").first
    }

    // MARK: States

    @Test(arguments: [
        ("working", AgentSession.State.working), ("blocked", .waiting), ("done", .done), ("failed", .failed),
    ])
    func aBackgroundSessionSaysItsState(state: String, expected: AgentSession.State) throws {
        #expect(try one(#""kind":"background","state":"\#(state)""#)?.state == expected)
    }

    @Test(arguments: [("busy", AgentSession.State.working), ("idle", .done), ("waiting", .waiting)])
    func anInteractiveSessionSaysItsStatus(status: String, expected: AgentSession.State) throws {
        #expect(try one(#""kind":"interactive","status":"\#(status)""#)?.state == expected)
    }

    /// Its process has nothing to do, but it is the user who has to go on.
    @Test func blockedWinsOverIdle() throws {
        #expect(try one(#""kind":"background","state":"blocked","status":"idle""#)?.state == .waiting)
    }

    @Test func anOpenPromptWinsOverTheState() throws {
        #expect(try one(#""kind":"background","state":"working","status":"waiting""#)?.state == .waiting)
    }

    @Test(arguments: [
        #""kind":"background","state":"stopped""#, #""kind":"background","state":"new one""#,
        #""kind":"interactive","status":"new one""#, #""kind":"interactive""#,
    ])
    func whatIsNotKnownIsLeftOut(fields: String) throws {
        #expect(try one(fields) == nil)
    }

    // MARK: Reasons

    @Test(arguments: [
        ("permission prompt", AgentSession.Reason.permission), ("input needed", .input), ("sandbox request", .sandbox),
        ("worker request", .worker), ("dialog open", .dialog), ("something new", .other),
    ])
    func aWaitKeepsItsReason(text: String, expected: AgentSession.Reason) throws {
        #expect(try one(#""kind":"interactive","status":"waiting","waitingFor":"\#(text)""#)?.reason == expected)
    }

    @Test func thereIsAReasonOnlyWhenOneIsGiven() throws {
        #expect(try one(#""kind":"background","state":"blocked""#)?.reason == nil)
        #expect(try one(#""kind":"interactive","status":"busy","waitingFor":"input needed""#)?.reason == nil)
    }

    // MARK: Fields

    @Test func readsAnInteractiveSession() throws {
        let found = try parse(
            #"[{"pid":42,"cwd":"/Users/eu/www/shop","kind":"interactive","startedAt":1500,"sessionId":"s-1","name":"Fix login","status":"busy"}]"#
        )
        #expect(
            found == [
                AgentSession(
                    id: "42-1500", project: "shop", name: "Fix login", state: .working, reason: nil,
                    startedAt: Date(timeIntervalSince1970: 1.5), pid: 42, attachID: nil)
            ])
    }

    @Test func aBackgroundSessionCanBeAttached() throws {
        let found = try one(#""kind":"background","state":"done""#)
        #expect(found?.attachID == "ab12")
        #expect(found?.id == "ab12")
    }

    /// `/clear` and a resumed task change the `sessionId`: it is still the same row.
    @Test func aNewConversationIsTheSameSession() throws {
        for kind in [#""kind":"background","state":"working""#, #""kind":"interactive","status":"busy""#] {
            #expect(try one(kind + #","sessionId":"s-1""#)?.id == one(kind + #","sessionId":"s-2""#)?.id)
        }
    }

    @Test func aNameIsOneLineOrNone() throws {
        let working = #""kind":"interactive","status":"busy","name":"#
        #expect(try one(working + #""  Fix\n the\tlogin ""#)?.name == "Fix the login")
        #expect(try one(working + #""  ""#)?.name == nil)
        #expect(try one(working + "null")?.name == nil)
    }

    @Test func theProjectIsTheFolder() throws {
        func project(_ cwd: String) throws -> String? {
            try parse(#"[{"pid":1,"cwd":"\#(cwd)","kind":"interactive","startedAt":1,"status":"busy"}]"#).first?.project
        }
        #expect(try project("/Users/eu/www/shop/") == "shop")
        #expect(try project("/Users/eu/a loja é") == "a loja é")
        #expect(try project("/") == "/")
    }

    // MARK: Broken answers

    @Test func aBrokenEntryDoesNotLoseTheOthers() throws {
        let good = #"{"pid":1,"cwd":"/x/shop","kind":"interactive","startedAt":1,"status":"busy"}"#
        let found = try parse(#"[7,null,{},{"cwd":5,"kind":"interactive"},{"cwd":"/x","kind":"interactive","status":"busy"},\#(good)]"#)
        #expect(found.map(\.project) == ["shop"])
    }

    @Test func aSessionListedTwiceIsOne() throws {
        let entry = #"{"pid":1,"cwd":"/x/shop","kind":"interactive","startedAt":1,"status":"busy"}"#
        #expect(try parse("[\(entry),\(entry)]").count == 1)
    }

    @Test func noSessionsIsAnAnswer() throws {
        #expect(try parse("[]").isEmpty)
        #expect(try parse(#"[{"id":"a","cwd":"/x","kind":"background","startedAt":1,"state":"stopped"}]"#).isEmpty)
    }

    /// An old version that prints something else, or a new one that changed the fields.
    @Test(arguments: ["", "error: unknown option '--json'", #"{"sessions":[]}"#, #"[{"folder":"/x","type":"interactive"}]"#])
    func anotherFormatIsAnError(answer: String) {
        #expect(throws: AgentSessionParser.UnknownFormat.self) { try parse(answer) }
    }
}
