import AppKit
import DrIslandCore
import SwiftUI

@MainActor
@Observable
final class IslandState {
    var expanded = false
    /// The pointer is on the open island's grip (`DragHandle`): a press there drags the island.
    @ObservationIgnored var overDragHandle = false
    /// The setup assistant, while it runs on this island: it stays open and shows it instead of the cards.
    var assistant: OnboardingStore?
    /// Set aside to use the Mac: the island behaves as usual and a tab under it offers to go back.
    var assistantMinimized = false
    /// The assistant when it is the one on screen.
    var shownAssistant: OnboardingStore? { assistantMinimized ? nil : assistant }
    /// Set by `IslandInstance`: the island's own controls set the assistant aside and bring it back.
    @ObservationIgnored var minimizeAssistant: (() -> Void)?
    @ObservationIgnored var resumeAssistant: (() -> Void)?
    /// The pointer is on the closed notch and the island is about to open: it grows a little.
    var noticing = false
    /// Counts clicks that landed outside the app's windows; whatever is popped up inside the island closes on one.
    var outsideClicks = 0
    /// Closes this island from one of its own controls (the «Editar» panel's link to Settings); set by `IslandInstance`.
    @ObservationIgnored var dismiss: (() -> Void)?
    /// Height of the visible expanded island (the panel itself is always max height); drives the hover hit area.
    var visibleHeight: CGFloat = 0
    var visibleWidth: CGFloat = 400
    /// Horizontal distance from the panel's centre to the open island's centre (0 at the top centre; off-centre the
    /// island follows the bar and is kept inside the screen).
    var visibleOffset: CGFloat = 0
    /// The taller of the two pages: the island stays open while the pointer is anywhere over either, so turning to the
    /// shorter page does not leave the pointer outside it and close the island.
    var hitHeight: CGFloat = 0
    /// How far the closed island grows to the left of the notch, for the music controls; 0 without them.
    var playingWidth: CGFloat = 0 {
        didSet { if oldValue != playingWidth { playingWidthChanged?() } }
    }
    @ObservationIgnored var playingWidthChanged: (() -> Void)?
    /// "+N mais" clicked: show the full list for that section until the island closes.
    var expandedPRGroups: [PRList: Set<PullRequestGroup.Kind>] = [:]
    var showAllJira = false
    var showAllBlocked = false
    /// Sprint lists opened with "+N mais": "t<sprint id>" for the tasks, "b<sprint id>" for the blocked ones, "a<sprint id>" for the approvals.
    var expandedSprintLists: Set<String> = []
    var showAllApprovals = false
    /// The tab the Git card (Meus / A rever) and the Jira card (Tasks / Aprovações) show; kept until the app quits.
    var gitTab: TwoListTab = .first
    var jiraTab: TwoListTab = .first
    /// Backlog groups (`BacklogGroup.id`) opened with "+N mais".
    var expandedBacklog: Set<String> = []
    /// Compose projects (`ContainerProject.id`) opened in the containers card.
    var expandedContainers: Set<String> = DemoData.isOn ? DemoData.expandedContainers : []
    /// The project (`ContainerProject.id`) whose «Parar» waits for a second click.
    var confirmingContainers: String? = DemoData.isOn ? DemoData.confirmingContainers : nil
    /// The memory card's button that waits for a second click.
    var confirmingMemory: MemoryConfirmation? = DemoData.isOn ? DemoData.confirmingMemory : nil
    /// The settings preview is driving the island, so closing it must not count as "the user saw the alerts".
    @ObservationIgnored var isPreview = false
    /// What the mini island shows while it is up; empty = hidden.
    var peek: [PRChange] = []
    /// Alerts that arrived while the island was open, shown as a notice inside it for a few seconds.
    var openNotice: [PRChange] = []
    /// An app is in full screen on this island's display: the border and the notification dots stay hidden (the mini island still shows).
    var fullscreen = false
    /// How the closed island gives while it is dragged, and as it lands (`LiquidDrag`, `LiquidEffect`).
    var stretch: CGFloat = 0
    /// A little over 1 while it is held.
    var lift: CGFloat = 1
    /// Held in the air by the pointer (or on its way to an edge): round all over, with a shadow under it.
    var lifted = false
    /// Turning into another closed shape (the pill into the bar, the bar into the column on a side): only a black shape of
    /// `shape`'s size is drawn, and what is written on the island waits until it has settled.
    var arriving = false
    var shape = CGSize.zero
    /// The launch splash has not played yet: the border and the dots wait for it. Cleared when the mini island folds back
    /// (or by `IslandInstance` if the splash never shows).
    var splashPending = IslandOverrides.showsSplash
    /// The page the island has settled on. `pageProgress` (0 = overview, 1 = management) follows the fingers while swiping.
    var page: IslandPage = .overview
    var pageProgress: Double = 0
    var isSwiping = false
    /// «Editar» mode: the blocks are compact tiles that can be dragged. Kept for the session only; while it is set,
    /// `IslandInstance` keeps the island open and ignores page swipes.
    var editingLayout = false {
        // The preferences' backup waits while editing; however it ends («Concluído», the island closing, the hotkey),
        // they are sent at once.
        didSet {
            guard oldValue != editingLayout else { return }
            NotificationCenter.default.post(name: editingLayout ? .settingsEditStarted : .settingsEditFinished, object: nil)
        }
    }

    /// Settles on a page (after a swipe, from the dots or from the sprint card). Reduce Motion cross-fades instead of sliding.
    func go(to target: IslandPage) {
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.38, dampingFraction: 0.88)) {
            page = target
            pageProgress = Double(target.rawValue)
            isSwiping = false
        }
    }
}
