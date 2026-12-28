import Foundation

/// GitHub's answer about the latest release.
public enum ReleaseParser {
    private struct Answer: Decodable {
        let tag_name: String
        let draft: Bool?
        let prerelease: Bool?
    }

    /// Nil for a draft or a pre-release, which do not count.
    public static func parse(_ data: Data) throws -> Release? {
        guard let answer = try? JSONDecoder().decode(Answer.self, from: data) else { throw UpdateError.invalidResponse }
        if answer.draft == true || answer.prerelease == true { return nil }
        guard let release = Release(tag: answer.tag_name) else { throw UpdateError.invalidResponse }
        return release
    }
}
