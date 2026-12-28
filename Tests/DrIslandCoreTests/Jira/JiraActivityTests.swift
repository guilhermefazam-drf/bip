import Foundation
import Testing

@testable import DrIslandCore

@Suite struct JiraActivityTests {
    private typealias Move = JiraActivity.Move
    private let me = "Rui Costa", ana = "Ana Silva"
    private func t(_ minutes: Double) -> Date { Date(timeIntervalSince1970: 1_800_000_000 + minutes * 60) }
    private func change(_ kind: PRChange.Kind, _ title: String = "X") -> PRChange {
        PRChange(prID: "jira-A-1", ref: "A-1", title: title, kind: kind)
    }
    /// The previous reading was at minute 0.
    private func kept(_ kind: PRChange.Kind, _ activity: JiraActivity, me: String? = "Rui Costa") -> [PRChange] {
        JiraDiff.attributed([change(kind)], activity: ["A-1": activity], me: me, since: t(0))
    }

    @Test func myOwnStatusMoveIsNotNews() {
        #expect(kept(.jiraStatus, JiraActivity(moves: [Move(field: .status, date: t(2), author: me)])).isEmpty)
    }

    @Test func someoneElsesStatusMoveIsNewsWithItsDate() {
        let result = kept(.jiraStatus, JiraActivity(moves: [Move(field: .status, date: t(2), author: ana)]))
        #expect(result.map(\.occurredAt) == [t(2)])
    }

    @Test func theLastStatusMoveDecides() {
        let mineLast = [Move(field: .status, date: t(2), author: ana), Move(field: .status, date: t(3), author: me)]
        #expect(kept(.jiraStatus, JiraActivity(moves: mineLast)).isEmpty)
        let anasLast = [Move(field: .status, date: t(4), author: ana), Move(field: .status, date: t(3), author: me)]
        #expect(kept(.jiraStatus, JiraActivity(moves: anasLast)).count == 1)
    }

    @Test func aTaskITookOrApproveByMyselfIsNotNew() {
        #expect(kept(.jiraNew, JiraActivity(moves: [Move(field: .assignee, date: t(2), author: me, to: [me])])).isEmpty)
        #expect(kept(.jiraNew, JiraActivity(moves: [Move(field: .approvers, date: t(2), author: me, from: [ana], to: [ana, me])])).isEmpty)
    }

    @Test func aTaskSomeoneGaveMeIsNewEvenIfIThenMovedIt() {
        let moves = [Move(field: .assignee, date: t(2), author: ana, to: [me]), Move(field: .status, date: t(3), author: me)]
        #expect(kept(.jiraNew, JiraActivity(moves: moves)).map(\.occurredAt) == [t(2)])
    }

    @Test func anotherApproverAddedLaterDoesNotCountAsGivingItToMe() {
        let moves = [
            Move(field: .approvers, date: t(2), author: me, to: [me]),
            Move(field: .approvers, date: t(3), author: ana, from: [me], to: [ana, me]),
        ]
        #expect(kept(.jiraNew, JiraActivity(moves: moves)).isEmpty)
    }

    @Test func anOldAssignmentOfMineDoesNotHideAReopenedTask() {
        let moves = [Move(field: .assignee, date: t(-5000), author: me, to: [me]), Move(field: .status, date: t(2), author: ana)]
        #expect(kept(.jiraNew, JiraActivity(moves: moves)).map(\.occurredAt) == [t(2)])
    }

    @Test func aTaskCreatedByMeIsNotNewButOneCreatedForMeIs() {
        #expect(kept(.jiraNew, JiraActivity(created: t(2), creator: me)).isEmpty)
        #expect(kept(.jiraNew, JiraActivity(created: t(2), creator: ana)).map(\.occurredAt) == [t(2)])
    }

    @Test func approversIChangedAreNotNews() {
        #expect(kept(.jiraApprovers, JiraActivity(moves: [Move(field: .approvers, date: t(2), author: me, to: [ana])])).isEmpty)
        #expect(kept(.jiraApprovers, JiraActivity(moves: [Move(field: .approvers, date: t(2), author: ana, to: [ana])])).count == 1)
    }

    @Test func onlyMyCommentSinceTheLastReadingIsNotNews() {
        let comments = [JiraActivity.Comment(date: t(-60), author: ana), .init(date: t(2), author: me)]
        #expect(kept(.jiraComment, JiraActivity(comments: comments)).isEmpty)
    }

    @Test func aCommentOfSomeoneElseIsNewsEvenBeforeMine() {
        let comments = [JiraActivity.Comment(date: t(1), author: ana), .init(date: t(2), author: me)]
        #expect(kept(.jiraComment, JiraActivity(comments: comments)).map(\.occurredAt) == [t(1)])
    }

    @Test func withoutActivityOrMyNameNothingIsDropped() {
        let mine = JiraActivity(moves: [Move(field: .status, date: t(2), author: me)])
        #expect(JiraDiff.attributed([change(.jiraStatus)], activity: [:], me: me, since: t(0)) == [change(.jiraStatus)])
        #expect(kept(.jiraStatus, mine, me: nil).count == 1)
        #expect(kept(.jiraNew, JiraActivity()) == [change(.jiraNew)])
    }

    @Test func parsesAuthorsDatesAndNames() throws {
        let json = """
            {"key":"A-1","fields":{"created":"2026-12-22T17:39:00.000+0000","creator":{"displayName":"Ana Silva"}},
             "changelog":{"histories":[
              {"created":"2026-12-23T15:57:20.743+0000","author":{"displayName":"Rui Costa"},"items":[
                {"field":"status","fieldId":"status","fromString":"In Review","toString":"WT 4 QA test"},
                {"field":"Classificação","fieldId":"customfield_10754","toString":"Classificado para maior"}]},
              {"created":"2026-12-23T15:55:21.985+0000","author":{"displayName":"Rui Costa"},"items":[
                {"field":"Approvers","fieldId":"customfield_10127","fromString":"[Ana Silva]","toString":"[Ana Silva, Rui Costa]"}]},
              {"created":"2026-12-23T14:27:39.338+0000","author":{"displayName":"Ana Silva"},"items":[
                {"field":"assignee","fieldId":"assignee","toString":"Ana Silva"}]}]}}
            """
        let activity = try JiraActivityParser.issue(Data(json.utf8))
        #expect(activity.creator == "Ana Silva" && activity.created != nil)
        try #require(activity.moves.count == 3)
        #expect(activity.moves.map(\.field) == [.assignee, .approvers, .status])
        #expect(activity.moves.map(\.author) == ["Ana Silva", "Rui Costa", "Rui Costa"])
        #expect(activity.moves[1].from == ["Ana Silva"] && activity.moves[1].to == ["Ana Silva", "Rui Costa"])
    }

    @Test func parsesComments() throws {
        let json = #"{"total":1,"comments":[{"created":"2026-12-25T11:17:15.584+0000","author":{"displayName":"Ana Silva"}}]}"#
        #expect(try JiraActivityParser.comments(Data(json.utf8)).map(\.author) == ["Ana Silva"])
        #expect(throws: (any Error).self) { try JiraActivityParser.comments(Data("[]".utf8)) }
    }
}
