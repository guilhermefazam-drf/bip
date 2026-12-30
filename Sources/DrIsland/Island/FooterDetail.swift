/// How much of the footer is drawn, from everything to the least; each level also leaves out what the ones before do.
enum FooterDetail: Int, CaseIterable, Comparable {
    case full, noTitle, noWave, noName, noVersion, noCompanyLogo

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}
