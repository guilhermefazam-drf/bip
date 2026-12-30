import Foundation

/// How the «Gestão» page writes a number: at most one fraction digit, in the user's locale.
public enum SprintNumber {
    public static func format(_ value: Double, locale: Locale = .current) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)).locale(locale))
    }
}
