import Foundation
import Testing

@testable import DrIslandCore

@Suite struct ProfileListTests {
    private let dev: [String: SettingValue] = ["islandStyle": .string("camadas"), "alertSound": .bool(false)]
    private let review: [String: SettingValue] = ["islandStyle": .string("bento"), "alertSound": .bool(true)]

    @Test func startsWithOneProfileHoldingTheCurrentSettings() {
        let list = ProfileList(live: dev)
        #expect(list.profiles.count == 1)
        #expect(list.active.values == dev)
        #expect(list.inactiveValues.isEmpty)
        #expect(ProfileList(live: review).activeID == list.activeID)
    }

    @Test func switchingKeepsTheLiveValuesAndComingBackRestoresThem() throws {
        let first = ProfileList(live: dev)
        let two = first.adding(name: "Review", live: dev)
        let back = try #require(two.switching(to: first.activeID, live: review))
        #expect(back.apply == dev)
        let again = try #require(back.list.switching(to: two.activeID, live: dev))
        #expect(again.apply == review)
    }

    @Test func switchingToTheActiveOrAnUnknownProfileDoesNothing() {
        let list = ProfileList(live: dev)
        #expect(list.switching(to: list.activeID, live: dev) == nil)
        #expect(list.switching(to: UUID(), live: dev) == nil)
    }

    @Test func nextGoesRoundTheList() throws {
        let one = ProfileList(live: dev)
        let two = one.adding(name: "Review", live: dev)
        #expect(two.nextID == one.activeID)
        let back = try #require(two.switching(to: one.activeID, live: dev))
        #expect(back.list.nextID == two.activeID)
    }

    @Test func theLastProfileStaysAndRemovingTheActiveOneAppliesAnother() {
        let one = ProfileList(live: dev)
        #expect(one.removing(one.activeID).list == one)
        let two = one.adding(name: "Review", live: review)
        let removed = two.removing(two.activeID)
        #expect(removed.list.profiles.map(\.id) == [one.activeID])
        #expect(removed.apply == review)  // what the first one held when «Review» was made from it
        #expect(two.removing(one.activeID).apply == nil)
    }

    @Test func namesStayDistinctAndAreNeverEmpty() {
        let list = ProfileList(live: dev).adding(name: "Review", live: dev).adding(name: " Review ", live: dev)
        #expect(list.profiles.map(\.name) == [ProfileList.defaultName, "Review", "Review 2"])
        #expect(list.renaming(list.activeID, to: "  ").active.name == "Review 2")
        #expect(list.renaming(list.activeID, to: " Testes ").active.name == "Testes")
    }

    @Test func survivesEncodingAndRejectsDamage() throws {
        let list = ProfileList(live: dev).adding(name: "Review", live: review)
        #expect(ProfileList.decode(list.encoded()) == list)
        #expect(ProfileList.decode(nil) == nil)
        #expect(ProfileList.decode("") == nil)
        #expect(ProfileList.decode("{nada") == nil)
    }
}
