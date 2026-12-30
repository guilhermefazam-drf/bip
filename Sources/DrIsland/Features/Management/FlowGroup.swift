import DrIslandCore
import SwiftUI

/// The flow card's three status groups (to do, in progress, done), with what sits in each and the typical stay.
struct FlowGroup: Identifiable {
    let id: String
    let name: String
    let amount: Double
    /// The mean of the group's statuses' median stays, in days; nil when none has a finished stay.
    let days: Double?

    static let order: [(category: String, name: String)] = [("new", "Por fazer"), ("indeterminate", "Em curso"), ("done", "Concluído")]

    static func groups(_ rows: [FlowStatusRow]) -> [FlowGroup] {
        order.map { group in
            let inGroup = rows.filter { $0.category == group.category }
            let stays = inGroup.compactMap(\.medianDays)
            return FlowGroup(
                id: group.category, name: group.name, amount: inGroup.map(\.amount).reduce(0, +),
                days: stays.isEmpty ? nil : stays.reduce(0, +) / Double(stays.count))
        }
    }

    func color(_ palette: IslandPalette) -> Color {
        switch id {
        case "done": Color(palette.textTertiary)
        case "indeterminate": Color(palette.accent)
        default: Color(palette.surfaceRaised)
        }
    }
}
