import Foundation

/// A published version of the app.
public struct Release: Equatable, Sendable {
    public let tag: String
    public let version: AppVersion

    /// Nil unless the tag is only a version, which makes it safe to put in an address.
    public init?(tag: String) {
        guard let version = AppVersion(tag) else { return nil }
        self.tag = tag
        self.version = version
    }

    public var number: String { tag.first == "v" ? String(tag.dropFirst()) : tag }

    /// Built from the tag, never taken from the network.
    public var page: URL { URL(string: "https://github.com/\(Self.repository)/releases/tag/\(tag)")! }

    static let repository = "guilhermefazam-drf/dr-island"
}
