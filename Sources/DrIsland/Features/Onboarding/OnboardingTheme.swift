import DrIslandCore
import SwiftUI

/// The assistant's own look: the brand blue and the soft cards everything sits on.
enum OnboardingTheme {
    static let accent = Color(ThemeColor.brandBlue)
    static let sidebar = LinearGradient(
        colors: [Color(red: 0.05, green: 0.08, blue: 0.16), Color(ThemeColor.brandBlue).opacity(0.85)],
        startPoint: .top, endPoint: .bottom)
    static let cardFill = Color.primary.opacity(0.05)
    static let cardStroke = Color.primary.opacity(0.09)
    static let radius: CGFloat = 14
}
