import SwiftUI

private struct ListKeyCharactersKey: EnvironmentKey { static let defaultValue: Int? = nil }

extension EnvironmentValues {
    /// The longest key a card's rows can show (`ListKeyColumn`); nil lets each key take its own width.
    var listKeyCharacters: Int? {
        get { self[ListKeyCharactersKey.self] }
        set { self[ListKeyCharactersKey.self] = newValue }
    }
}
