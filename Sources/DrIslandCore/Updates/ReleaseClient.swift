import Foundation

/// The one request about the app's own releases: a `GET`, without signing in, that says nothing about the user.
public struct ReleaseClient: Sendable {
    static let url = URL(string: "https://api.github.com/repos/\(Release.repository)/releases/latest")!
    static let sizeLimit = 1_000_000

    private let urlSession: URLSession

    public init(configuration: URLSessionConfiguration = .ephemeral) {
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = 15
        urlSession = URLSession(configuration: configuration)
    }

    public func latest() async throws -> Release? {
        var request = URLRequest(url: Self.url)
        request.httpMethod = "GET"
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        // Fixed, so they do not give away the app's version, the system's or the language.
        request.setValue("dr-island", forHTTPHeaderField: "User-Agent")
        request.setValue("en", forHTTPHeaderField: "Accept-Language")
        let data: Data
        let response: URLResponse
        do { (data, response) = try await urlSession.data(for: request) } catch { throw UpdateError.offline }
        switch (response as? HTTPURLResponse)?.statusCode {
        case 200: break
        case 403, 429: throw UpdateError.rateLimited
        default: throw UpdateError.unavailable
        }
        guard data.count <= Self.sizeLimit else { throw UpdateError.invalidResponse }
        return try ReleaseParser.parse(data)
    }
}
