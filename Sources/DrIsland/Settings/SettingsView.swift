import DrIslandCore
import SwiftUI

/// The settings window: a sidebar with the pages grouped by what they are about, and the page on the right.
struct SettingsView: View {
    let store: UsageStore
    let prStore: PullRequestStore
    let jiraStore: JiraStore
    let costStore: CostStore
    let historySync: HistorySyncStore
    let updates: UpdateStore
    @State private var page: SettingsPage = {
        let pending = UserDefaults.standard.string(forKey: SettingsPage.pendingKey).flatMap(SettingsPage.init(rawValue:))
        UserDefaults.standard.removeObject(forKey: SettingsPage.pendingKey)
        return pending ?? .general
    }()

    @AppStorage(SettingsKey.profiles) private var storedProfiles = ""

    /// Which profile the options of this window change; empty with only one.
    private var activeProfile: String {
        guard let list = ProfileList.decode(storedProfiles), list.profiles.count > 1 else { return "" }
        return "Perfil: \(list.active.name)"
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $page) {
                ForEach(SettingsPage.Group.allCases) { group in
                    Section(group.title) {
                        ForEach(SettingsPage.allCases.filter { $0.group == group }) { page in
                            Label(page.title, systemImage: page.icon).tag(page)
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 170, ideal: 190, max: 230)
            .safeAreaInset(edge: .bottom) {
                Text("BIP \(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")")
                    .font(.caption2).foregroundStyle(.tertiary).padding(.vertical, 8)
            }
        } detail: {
            detail.navigationTitle(page.title).navigationSubtitle(activeProfile)
        }
        .frame(minWidth: 720, idealWidth: 780, minHeight: 480, idealHeight: 600)
        .onReceive(NotificationCenter.default.publisher(for: .showSettingsPage)) { note in
            if let raw = note.object as? String, let target = SettingsPage(rawValue: raw) { page = target }
        }
    }

    @ViewBuilder private var detail: some View {
        switch page {
        case .general: GeneralPage(sync: historySync)
        case .profiles: ProfilesPage()
        case .cards: CardsPage()
        case .appearance: AppearancePage()
        case .claude: ClaudePage(store: store, costStore: costStore)
        case .github: GitHubPage(store: prStore)
        case .jira: JiraPage(store: jiraStore)
        case .focus: FocusPage()
        case .containers: ContainersPage()
        case .shortcuts: ShortcutsPage()
        case .alerts: AlertsPage()
        case .activity: ActivityPage()
        case .about: AboutPage(updates: updates)
        }
    }
}
