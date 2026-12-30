import AppKit
import Combine
import DrIslandCore
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let store = UsageStore()
    private let prStore = PullRequestStore()
    private let jiraStore = JiraStore()
    private let musicStore = MusicStore()
    private let costStore = CostStore()
    private let focusStore = FocusStore()
    private let containersStore = ContainersStore()
    private let memoryStore = MemoryStore()
    private let sessionsStore = SessionsStore()
    private let historySync = HistorySyncStore()
    private let updateStore = UpdateStore()
    private let activityMonitor = ActivityMonitor()
    private var island: IslandController?
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    private let managementStore = ManagementStore()
    private let sprintRisk = SprintRiskMonitor()
    private var nap: NSObjectProtocol?
    private let hotKey = HotKeyManager()
    private var cancellables = Set<AnyCancellable>()
    private var summaryItems: [NSMenuItem] = []
    private let launchPlan: LaunchPlan

    init(launchPlan: LaunchPlan) {
        self.launchPlan = launchPlan
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        ErrorLog.install()
        Settings.registerDefaults()
        if DemoData.isOn { DemoData.applySettings() }
        // The island is a transparent, click-through panel, so macOS may treat the app as hidden and throttle its timers.
        nap = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep, reason: "Atualizar uso do Claude, PRs e Jira")
        LoginItem.reclaim()
        setupMainMenu()
        setupStatusItem()
        let island = IslandController(
            store: store, prStore: prStore, jiraStore: jiraStore, musicStore: musicStore, costStore: costStore, focusStore: focusStore,
            managementStore: managementStore, containersStore: containersStore, memoryStore: memoryStore,
            sessionsStore: sessionsStore, updateStore: updateStore
        ) { [weak self] in self?.openSettings() }
        island.start()
        self.island = island
        NotificationCenter.default.addObserver(forName: .openSettingsWindow, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.openSettings() }
        }
        NotificationCenter.default.addObserver(forName: .newSessionTest, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.store.simulateNewSession() }
        }
        NotificationCenter.default.addObserver(forName: .prConfettiTest, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.prStore.simulateAlert(kind: .approved) }
        }
        NotificationCenter.default.addObserver(forName: .prAlertTest, object: nil, queue: .main) { [weak self] note in
            // The object, when there is one, is the raw value of the kind to show (snapshots); the settings button cycles.
            let kind = (note.object as? String).flatMap(PRChange.Kind.init(rawValue:))
            MainActor.assumeIsolated { self?.prStore.simulateAlert(kind: kind) }
        }
        NotificationCenter.default.addObserver(forName: .openOnboarding, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.openOnboarding(firstRun: false) }
        }
        store.onNewSession = { [weak self] in
            guard let self else { return }
            let defaults = UserDefaults.standard
            guard defaults.bool(forKey: SettingsKey.claudeNewSessionNotice) else { return }
            // The mini island opens right away and the comet laps its outline (the notch ring is hidden while it is up).
            let delay = defaults.bool(forKey: SettingsKey.claudeNewSessionAnimation) ? 0.15 : 0
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                MainActor.assumeIsolated {
                    self.prStore.showTransient([PRChange(prID: "claude-session", ref: "Claude", title: "Nova sessão", kind: .claudeSession)]
                    )
                }
            }
        }
        sessionsStore.onAlert = { [weak self] changes in self?.prStore.announceEphemeral(changes) }
        updateStore.onAlert = { [weak self] changes in self?.prStore.announceEphemeral(changes) }
        jiraStore.onAlert = { [weak self] changes, silent in self?.prStore.register(changes, silent: silent) }
        sprintRisk.onAlert = { [weak self] changes in self?.prStore.register(changes) }
        jiraStore.onSecondReviewKeys = { [weak self] keys in self?.prStore.applySecondReviewKeys(keys) }
        ProfileStore.checkStored()
        hotKey.start()
        // Right after launch the network path often flaps while the Mac is still connecting: show the logo instead of
        // "Offline"/"Online" in the mini island. The red border still marks a connection that stays down.
        let launchedAt = Date()
        let isLaunching = { Date().timeIntervalSince(launchedAt) < 15 }
        NetworkMonitor.shared.onReconnect = { [weak self] in
            self?.refresh()
            guard !isLaunching() else { return }
            self?.prStore.showTransient([PRChange(prID: "network", ref: "Rede", title: "Online", kind: .online)])
        }
        NetworkMonitor.shared.onDisconnect = { [weak self] in
            guard !isLaunching() else { return }
            self?.prStore.showTransient([PRChange(prID: "network", ref: "Rede", title: "Offline", kind: .offline)])
        }
        if IslandOverrides.showsSplash {
            // Give the panels a moment to be on screen before the mini island opens.
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in
                MainActor.assumeIsolated { self?.prStore.showTransient([PRChange(prID: "splash", ref: "", title: "", kind: .splash)]) }
            }
        }
        if let path = ProcessInfo.processInfo.environment["DR_ISLAND_SNAPSHOT"] {
            // Development aid: also draw the menu bar button (the island snapshot is written by IslandController).
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) { [weak self] in
                guard let button = self?.statusItem?.button, let rep = button.bitmapImageRepForCachingDisplay(in: button.bounds) else {
                    return
                }
                button.cacheDisplay(in: button.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path + ".menubar.png"))
            }
        }
        if let folder = SettingsSnapshot.folder {
            Task {
                try? await Task.sleep(for: .seconds(1))
                await SettingsSnapshot.write(to: folder) { self.settingsView }
            }
        }
        if DemoData.isOn {
            // Made-up data only: no network, no players, no history sync.
            store.loadDemo()
            prStore.loadDemo()
            jiraStore.loadDemo()
            musicStore.loadDemo()
            costStore.loadDemo()
            containersStore.loadDemo()
            memoryStore.loadDemo()
            sessionsStore.loadDemo()
            focusStore.start()
            updateStore.start()  // only answers with `DR_ISLAND_FAKE_UPDATE`
            // Development aid: `DR_ISLAND_ONBOARDING=<step 0-5>` (with `DR_ISLAND_DEMO=1`) opens the assistant on that step.
            if let step = ProcessInfo.processInfo.environment["DR_ISLAND_ONBOARDING"].flatMap(Int.init) {
                let assistant = OnboardingStore(sync: historySync, firstRun: false)
                assistant.step = OnboardingStep(rawValue: step) ?? .welcome
                island.showAssistant(assistant)
                if step < 0 { island.minimizeAssistant() }
            }
            return
        }
        // Sources stop reading while the screens sleep or the session is locked (`ActivityGate`).
        activityMonitor.start()
        if Settings.claudeOfficialFallback { StatusLineInstaller().refreshScript() }
        store.start()
        prStore.start()
        jiraStore.start()
        musicStore.start()
        costStore.start()
        focusStore.start()
        historySync.start()
        memoryStore.start()
        sessionsStore.start()
        updateStore.start()
        sprintRisk.start()
        if launchPlan == .firstRun || launchPlan == .resume { openOnboarding(firstRun: true) }
    }

    private func openOnboarding(firstRun: Bool) {
        island?.showAssistant(OnboardingStore(sync: historySync, firstRun: firstRun))
    }

    /// Nothing stays paused without the card that can resume it.
    func applicationWillTerminate(_ notification: Notification) { memoryStore.resumeAll() }

    /// An accessory app has no visible menu bar, but without an Edit menu the standard
    /// ⌘X/⌘C/⌘V/⌘A shortcuts never reach text fields (so pasting the Jira token would fail).
    private func setupMainMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Sair do BIP", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu

        let editItem = NSMenuItem()
        main.addItem(editItem)
        let edit = NSMenu(title: "Editar")
        edit.addItem(withTitle: "Anular", action: Selector(("undo:")), keyEquivalent: "z")
        let redo = edit.addItem(withTitle: "Refazer", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        edit.addItem(.separator())
        edit.addItem(withTitle: "Cortar", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copiar", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Colar", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Selecionar tudo", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = edit
        NSApp.mainMenu = main
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "gauge.with.dots.needle.50percent", accessibilityDescription: "BIP")
        let menu = NSMenu()
        // Only while a newer version is waiting to be installed.
        let update = menu.addItem(withTitle: "", action: #selector(openUpdatePage), keyEquivalent: "")
        update.target = self
        update.tag = Self.updateTag
        update.isHidden = true
        // Summary lines (kept current in menuNeedsUpdate): the whole island, for people who run without it.
        for _ in 0..<4 {
            let line = NSMenuItem(title: "", action: nil, keyEquivalent: "")
            line.isEnabled = false
            summaryItems.append(line)
            menu.addItem(line)
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Atualizar agora", action: #selector(refresh), keyEquivalent: "r").target = self
        let mute = menu.addItem(withTitle: "Silenciar avisos", action: #selector(toggleMute(_:)), keyEquivalent: "")
        mute.target = self
        mute.tag = Self.muteTag
        // Only while the island was dragged away from its default place on some screen.
        let reset = menu.addItem(withTitle: "Repor ilha ao centro", action: #selector(resetPlacements), keyEquivalent: "")
        reset.target = self
        reset.tag = Self.resetPlacementTag
        reset.isHidden = !Settings.hasCustomPlacement
        // One tick per connected monitor, filled in menuNeedsUpdate.
        let screens = menu.addItem(withTitle: "Monitores", action: nil, keyEquivalent: "")
        screens.submenu = NSMenu()
        screens.tag = Self.screensTag
        menu.delegate = self
        menu.addItem(withTitle: "Acerca do BIP", action: #selector(showAbout), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Atividade…", action: #selector(openHistory), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Definições…", action: #selector(openSettings), keyEquivalent: ",").target = self
        menu.addItem(withTitle: "Registo de erros…", action: #selector(openLog), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Reiniciar BIP", action: #selector(restart), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Sair do BIP", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        statusItem = item
        // The percentage next to the icon follows the usage and the setting.
        observeStatusTitle()
        NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification).sink { [weak self] _ in self?.updateStatusTitle() }
            .store(in: &cancellables)
        updateStatusTitle()
        // While the focus timer runs, the menu bar shows the time left (it needs a tick every second).
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.updateStatusTitle() } }
    }

    /// Redraws the title whenever a store value it reads changes. Observation fires once per registration (before the
    /// change lands), so each round re-registers on the next main-actor turn and reads the new value.
    private func observeStatusTitle() {
        withObservationTracking {
            updateStatusTitle()
        } onChange: { [weak self] in
            Task { @MainActor in self?.observeStatusTitle() }
        }
    }

    /// The text next to the menu bar icon: the focus timer while it runs, else the session percentage (if enabled).
    private func updateStatusTitle() {
        if focusStore.timer.isRunning {
            let seconds = Int(focusStore.timer.remaining(now: Date(), focusStore.config).rounded(.up))
            let symbol = focusStore.timer.phase == .focus ? "●" : "☕︎"
            setStatusText("\(symbol) \(Duration.seconds(seconds).formatted(.time(pattern: .minuteSecond)))")
            return
        }
        let show = UserDefaults.standard.bool(forKey: SettingsKey.menuBarText) && store.hasValue
        setStatusText(show ? "\(Int((store.sessionFraction * 100).rounded()))%" : "")
    }

    /// Icon plus text, laid out by the system (variable width, monospaced digits so a ticking timer does not jitter).
    private func setStatusText(_ text: String) {
        guard let button = statusItem?.button, button.title != text else { return }
        button.imagePosition = text.isEmpty ? .imageOnly : .imageLeft
        button.attributedTitle = NSAttributedString(
            string: text,
            attributes: [
                .font: NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular),
                .baselineOffset: 0,
            ])
    }

    private func refreshSummary() {
        func percent(_ f: Double) -> String { "\(store.isEstimate ? "≈" : "")\(Int((f * 100).rounded()))%" }
        var lines: [String] = []
        if store.hasValue {
            let reset = store.sessionResetsAt.map { " · reinicia em \(RemainingTime.string(until: $0))" } ?? ""
            func origin(_ source: UsageSource) -> String {
                source.officialDate.map { " · " + UsageFallback.label(receivedAt: $0, now: Date()) } ?? ""
            }
            lines.append("Sessão: \(percent(store.sessionFraction))\(reset)\(origin(store.sessionSource))")
            // The "≈" is the session's: the week is never estimated.
            lines.append(
                store.weeklyFraction.map { "Semana: \(Int(($0 * 100).rounded()))%\(origin(store.weeklySource))" } ?? "Semana: —")
        } else {
            lines += ["Sessão: sem dados", "Semana: —"]
        }
        lines.append(
            Settings.githubEnabled
                ? "PRs: \(prStore.snapshot.authored.count) meus · \(prStore.snapshot.reviewRequested.count) a rever"
                : "PRs: desligado")
        lines.append(
            Settings.jiraEnabled
                ? "Jira: \(jiraStore.tasks.count) tasks"
                    + (Settings.jiraApproverEnabled ? ", \(jiraStore.approvals.filter { !$0.isBlocked }.count) a aprovar" : "")
                : "Jira: desligado")
        for (item, text) in zip(summaryItems, lines) { item.title = text }
    }

    private static let muteTag = 101
    private static let resetPlacementTag = 102
    private static let updateTag = 103
    private static let screensTag = 104

    /// The checkmark follows the setting, which can also be changed from the settings window.
    func menuNeedsUpdate(_ menu: NSMenu) {
        refreshSummary()
        let update = menu.item(withTag: Self.updateTag)
        update?.isHidden = updateStore.pending == nil
        update?.title = updateStore.pending.map { "Versão \($0.number) disponível…" } ?? ""
        menu.item(withTag: Self.muteTag)?.state = UserDefaults.standard.bool(forKey: SettingsKey.quietMuted) ? .on : .off
        menu.item(withTag: Self.resetPlacementTag)?.isHidden = !Settings.hasCustomPlacement
        if let screens = menu.item(withTag: Self.screensTag) {
            screens.isHidden = !Settings.showIsland
            fillScreens(screens.submenu)
        }
    }

    private func fillScreens(_ menu: NSMenu?) {
        menu?.removeAllItems()
        let shown = IslandController.shownScreenIDs()
        var seen: [String: Int] = [:]
        for screen in NSScreen.screens {
            let name = screen.localizedName
            seen[name, default: 0] += 1
            // Two monitors of the same model would otherwise read the same.
            let title = seen[name] == 1 ? name : "\(name) (\(seen[name] ?? 0))"
            let item = menu?.addItem(withTitle: title, action: #selector(toggleScreen(_:)), keyEquivalent: "")
            item?.target = self
            item?.representedObject = screen.stableID
            item?.state = shown.contains(screen.stableID) ? .on : .off
        }
    }

    @objc private func toggleScreen(_ item: NSMenuItem) {
        guard let id = item.representedObject as? String else { return }
        let list = ScreenChoice.toggling(
            id, connected: NSScreen.screens.map(\.stableID), shown: IslandController.shownScreenIDs(),
            disabled: UserDefaults.standard.string(forKey: SettingsKey.disabledScreens) ?? "")
        // The list first: it only counts once the island is on «all screens».
        UserDefaults.standard.set(list, forKey: SettingsKey.disabledScreens)
        UserDefaults.standard.set(true, forKey: SettingsKey.showOnAllScreens)
    }

    @objc private func resetPlacements() { Settings.resetAllPlacements() }

    @objc private func toggleMute(_ item: NSMenuItem) {
        let muted = !UserDefaults.standard.bool(forKey: SettingsKey.quietMuted)
        UserDefaults.standard.set(muted, forKey: SettingsKey.quietMuted)
        item.state = muted ? .on : .off
    }

    @objc private func openUpdatePage() { updateStore.openPage() }

    @objc private func openHistory() { SettingsPage.openActivity(today: false) }

    @objc private func openLog() { SettingsPage.openErrorLog() }

    @objc private func restart() { ErrorLog.relaunch() }

    @objc private func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [
            .credits: NSAttributedString(
                string: "Central de controlo do dia de trabalho no notch: Claude, PRs, Jira, música e atalhos.\nDoutor Finanças")
        ])
    }

    @objc private func refresh() { store.refreshNow(); prStore.refreshNow(); jiraStore.refreshNow() }

    private var settingsView: SettingsView {
        SettingsView(
            store: store, prStore: prStore, jiraStore: jiraStore, costStore: costStore, historySync: historySync, updates: updateStore)
    }

    @objc func openSettings() {
        if settingsWindow == nil {
            let window = NSWindow(
                contentViewController: NSHostingController(rootView: settingsView))
            window.title = "Definições do BIP"
            window.styleMask = [.titled, .closable, .miniaturizable, .resizable]
            window.setContentSize(NSSize(width: 780, height: 600))
            window.minSize = NSSize(width: 720, height: 480)
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
    }
}
