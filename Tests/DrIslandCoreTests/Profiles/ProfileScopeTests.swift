import Foundation
import Testing

@testable import DrIslandCore

@Suite struct ProfileScopeTests {
    @Test func everyKeyOfAProfileIsASettingOfTheApp() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../..")
        let source = try String(
            contentsOf: root.appendingPathComponent("Sources/DrIsland/Settings/SettingsKey.swift"), encoding: .utf8)
        for key in ProfileScope.keys { #expect(source.contains("= \"\(key)\""), "\(key)") }
    }

    @Test func aSwitchCountsWhenAnyProfileHasIt() {
        let off: [String: SettingValue] = ["showSessions": .bool(false)]
        let on: [String: SettingValue] = ["showSessions": .bool(true)]
        #expect(ProfileScope.anyOn("showSessions", in: [off, on]))
        #expect(!ProfileScope.anyOn("showSessions", in: [off, [:]]))
    }
}
