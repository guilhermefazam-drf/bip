import DrIslandCore
import SwiftUI

/// The cards' own on/off options, read and written by block. The cards without one are only shown or hidden in the
/// layout (see `CardSwitch`).
struct CardOptions: DynamicProperty {
    @AppStorage(SettingsKey.showSprint) var sprint = true
    @AppStorage(SettingsKey.jiraBacklogEnabled) var backlog = true
    @AppStorage(SettingsKey.showFocus) var focus = false
    @AppStorage(SettingsKey.showHistory) var history = false
    @AppStorage(SettingsKey.showMusic) var music = true
    @AppStorage(SettingsKey.showTimeline) var timeline = false
    @AppStorage(SettingsKey.showContainers) var containers = false
    @AppStorage(SettingsKey.showMemory) var memory = false
    @AppStorage(SettingsKey.showSessions) var sessions = false

    func value(_ block: IslandBlock) -> Bool? {
        switch block {
        case .sprint: sprint
        case .backlog: backlog
        case .focus: focus
        case .history: history
        case .music: music
        case .timeline: timeline
        case .containers: containers
        case .memory: memory
        case .sessions: sessions
        case .claude, .pullRequests, .jira, .alerts, .briefing: nil
        }
    }

    func set(_ block: IslandBlock, _ on: Bool) {
        switch block {
        case .sprint: sprint = on
        case .backlog: backlog = on
        case .focus: focus = on
        case .history: history = on
        case .music: music = on
        case .timeline: timeline = on
        case .containers: containers = on
        case .memory: memory = on
        case .sessions: sessions = on
        case .claude, .pullRequests, .jira, .alerts, .briefing: break
        }
    }
}
