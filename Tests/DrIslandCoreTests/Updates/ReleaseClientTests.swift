import Foundation
import Testing

@testable import DrIslandCore

/// Answers every request of a session built with it, so no test talks to GitHub.
private final class FakeGitHub: URLProtocol {
    nonisolated(unsafe) static var answer: (status: Int, body: String)? = nil
    nonisolated(unsafe) static var requests: [URLRequest] = []

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        Self.requests.append(request)
        guard let answer = Self.answer, let url = request.url,
            let response = HTTPURLResponse(url: url, statusCode: answer.status, httpVersion: nil, headerFields: nil)
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(answer.body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

@Suite(.serialized) struct ReleaseClientTests {
    private func latest(_ answer: (status: Int, body: String)?) async throws -> Release? {
        FakeGitHub.answer = answer
        FakeGitHub.requests = []
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [FakeGitHub.self]
        return try await ReleaseClient(configuration: configuration).latest()
    }

    @Test func asksOnceWithAGet() async throws {
        #expect(try await latest((200, #"{"tag_name":"v1.5.0"}"#))?.number == "1.5.0")
        let request = try #require(FakeGitHub.requests.first)
        #expect(FakeGitHub.requests.count == 1 && request.httpMethod == "GET" && request.httpBody == nil)
        #expect(request.url?.absoluteString == "https://api.github.com/repos/guilhermefazam-drf/dr-island/releases/latest")
    }

    /// Fixed values: nothing about the user, the Mac, the app's version or the language.
    @Test func theRequestSaysNothingAboutTheUser() async throws {
        _ = try await latest((200, #"{"tag_name":"v1.5.0"}"#))
        let headers = try #require(FakeGitHub.requests.first?.allHTTPHeaderFields)
        #expect(headers["User-Agent"] == "dr-island" && headers["Accept-Language"] == "en")
        #expect(headers["Accept"] == "application/vnd.github+json")
        #expect(headers["Authorization"] == nil && headers["Cookie"] == nil)
    }

    @Test(arguments: [(403, UpdateError.rateLimited), (429, .rateLimited), (404, .unavailable), (500, .unavailable)])
    func aRefusalSaysWhy(status: Int, error: UpdateError) async {
        await #expect(throws: error) { try await latest((status, "{}")) }
    }

    @Test func noNetworkIsOffline() async {
        await #expect(throws: UpdateError.offline) { try await latest(nil) }
    }

    @Test func aHugeAnswerIsRefused() async {
        let body = #"{"tag_name":"v1.5.0","body":""# + String(repeating: "a", count: ReleaseClient.sizeLimit) + #""}"#
        await #expect(throws: UpdateError.invalidResponse) { try await latest((200, body)) }
    }
}
