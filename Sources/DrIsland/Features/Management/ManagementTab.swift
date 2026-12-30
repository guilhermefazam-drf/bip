/// The «Gestão» page's tabs: the charts, and what the team takes to its meetings.
enum ManagementTab: String, CaseIterable {
    case sprint, daily, closing

    var title: String {
        switch self {
        case .sprint: "Sprint"
        case .daily: "Daily"
        case .closing: "Fecho"
        }
    }
}
