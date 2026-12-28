/// A version such as «1.10.0», compared number by number.
public struct AppVersion: Comparable, Hashable, Sendable {
    /// Without trailing zeros, so that 1.4 and 1.4.0 are the same.
    public let parts: [Int]

    public init?(_ text: String) {
        let numbers = text.first == "v" ? text.dropFirst() : Substring(text)
        let pieces = numbers.split(separator: ".", omittingEmptySubsequences: false)
        guard (1...4).contains(pieces.count) else { return nil }
        var parts: [Int] = []
        for piece in pieces {
            guard (1...6).contains(piece.count), piece.allSatisfy({ $0.isASCII && $0.isNumber }), let number = Int(piece) else {
                return nil
            }
            parts.append(number)
        }
        while parts.count > 1, parts.last == 0 { parts.removeLast() }
        self.parts = parts
    }

    public static func < (a: AppVersion, b: AppVersion) -> Bool { a.parts.lexicographicallyPrecedes(b.parts) }
}
