/// The questions a lead asks about the sprint, one short card each.
enum ManagementInsight: CaseIterable, Identifiable {
    case goal, scope, waits, cycle, repeaters, hygiene, bugAging

    var id: Self { self }
}
