import Foundation

enum SettingsPage: String, CaseIterable, Identifiable {
    case general, profiles, cards, appearance, claude, github, jira, focus, containers, shortcuts, alerts, activity, about

    var id: String { rawValue }
    /// UserDefaults key that asks the next settings window to open on a given page.
    static let pendingKey = "settingsPagePending"

    enum Group: String, CaseIterable, Identifiable {
        case island, sources, tools, alerts, about
        var id: String { rawValue }
        var title: String {
            switch self {
            case .island: return "Ilha"
            case .sources: return "Fontes"
            case .tools: return "Ferramentas"
            case .alerts: return "Avisos"
            case .about: return "BIP"
            }
        }
    }

    var group: Group {
        switch self {
        case .general, .profiles, .cards, .appearance: return .island
        case .claude, .github, .jira: return .sources
        case .focus, .containers, .shortcuts: return .tools
        case .alerts, .activity: return .alerts
        case .about: return .about
        }
    }

    var title: String {
        switch self {
        case .general: return "Geral"
        case .profiles: return "Perfis"
        case .cards: return "Cards"
        case .appearance: return "Aparência"
        case .claude: return "Claude"
        case .github: return "GitHub"
        case .jira: return "Jira"
        case .focus: return "Foco"
        case .containers: return "Containers"
        case .shortcuts: return "Apps no rodapé"
        case .alerts: return "Avisos"
        case .activity: return "Atividade"
        case .about: return "Acerca e diagnóstico"
        }
    }

    var icon: String {
        switch self {
        case .general: return "gearshape"
        case .profiles: return "person.2"
        case .cards: return "rectangle.3.group"
        case .appearance: return "paintbrush"
        case .claude: return "gauge.with.dots.needle.50percent"
        case .github: return "arrow.triangle.pull"
        case .jira: return "checklist"
        case .focus: return "timer"
        case .containers: return "shippingbox"
        case .shortcuts: return "square.grid.2x2"
        case .alerts: return "bell.badge"
        case .activity: return "clock.arrow.circlepath"
        case .about: return "info.circle"
        }
    }
}

extension SettingsPage {
    /// Opens the settings window on `page`, whether or not it is already open.
    @MainActor static func open(_ page: SettingsPage) {
        UserDefaults.standard.set(page.rawValue, forKey: pendingKey)  // read when the window is created
        NotificationCenter.default.post(name: .openSettingsWindow, object: nil)
        NotificationCenter.default.post(name: .showSettingsPage, object: page.rawValue)  // and when it already exists
    }

    /// «Atividade» on the last 30 days, or on today with its chart.
    @MainActor static func openActivity(today: Bool) {
        UserDefaults.standard.set(today ? 0 : ActivityPage.wholeHistory, forKey: SettingsKey.activityPeriod)
        open(.activity)
    }

    @MainActor static func openErrorLog() {
        UserDefaults.standard.set(AboutPage.Tab.log.rawValue, forKey: SettingsKey.aboutTab)
        open(.about)
    }
}
