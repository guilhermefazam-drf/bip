/// The width of the key column («TEP-52», «#2595») in list rows, so titles line up whatever the key's length.
/// A card sets the longest key it can show (in characters); keys are monospaced, so that fixes the width.
///
/// It is worked out, not measured: AppKit can answer with no font (it did once, on 28 Dec 2026), and measuring text
/// with that ends the app.
public enum ListKeyColumn {
    /// How wide a character of the system's monospaced font is, for each point of its size (1266 of 2048 units). The
    /// same at every size and weight the rows use; `ListKeyColumnTests` compares it with the real font.
    static let advance = 1266.0 / 2048

    /// The column for keys of up to `characters` characters at a type size, in whole points.
    public static func width(characters: Int, size: Double) -> Double {
        guard characters > 0, size > 0, size.isFinite else { return 0 }
        return (Double(characters) * size * advance).rounded(.up)
    }

    /// The longest key among `keys`, in characters (0 when there are none).
    public static func longest<S: Sequence>(_ keys: S) -> Int where S.Element == String {
        keys.reduce(0) { max($0, $1.count) }
    }
}
