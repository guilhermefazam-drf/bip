import Foundation

extension JiraClient {
    static func activityURL(site: URL, key: String) -> URL? {
        var components = URLComponents(url: site.appendingPathComponent("rest/api/3/issue/\(key)"), resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "fields", value: "created,creator"), URLQueryItem(name: "expand", value: "changelog")]
        return components?.url
    }

    static func latestCommentsURL(site: URL, key: String) -> URL? {
        var components = URLComponents(
            url: site.appendingPathComponent("rest/api/3/issue/\(key)/comment"), resolvingAgainstBaseURL: false)
        components?.queryItems = [URLQueryItem(name: "orderBy", value: "-created"), URLQueryItem(name: "maxResults", value: "50")]
        return components?.url
    }

    /// Who made each of `changes` and when (`JiraDiff.attributed`): the history of the tasks that changed and the latest
    /// comments of the commented ones, a few at a time. All requests are GETs. A task that cannot be read is listed in
    /// `failed` and left out of `activity`.
    public func fetchActivity(
        _ config: JiraConfig, for changes: [PRChange]
    ) async -> (activity: [String: JiraActivity], failed: [String]) {
        let kinds = Dictionary(grouping: changes, by: \.ref).mapValues { Set($0.map(\.kind)) }
        guard let (site, header) = try? prepare(config) else { return ([:], kinds.keys.sorted()) }
        return await withTaskGroup(of: (String, JiraActivity?).self) { group in
            var pending = kinds.sorted { $0.key < $1.key }[...]
            var activity: [String: JiraActivity] = [:]
            var failed: [String] = []
            func addNext() {
                guard let (key, kinds) = pending.popFirst() else { return }
                group.addTask { (key, try? await readActivity(site: site, header: header, key: key, kinds: kinds)) }
            }
            for _ in 0..<Self.changelogConcurrency { addNext() }
            while let (key, read) = await group.next() {
                if let read { activity[key] = read } else { failed.append(key) }
                addNext()
            }
            return (activity, failed.sorted())
        }
    }

    private func readActivity(site: URL, header: String, key: String, kinds: Set<PRChange.Kind>) async throws -> JiraActivity {
        var activity = JiraActivity()
        if kinds != [.jiraComment] {
            guard let url = Self.activityURL(site: site, key: key) else { throw JiraError.invalidSite }
            activity = try JiraActivityParser.issue(try await get(url, authorization: header))
        }
        if kinds.contains(.jiraComment) {
            guard let url = Self.latestCommentsURL(site: site, key: key) else { throw JiraError.invalidSite }
            activity.comments = try JiraActivityParser.comments(try await get(url, authorization: header)).sorted { $0.date < $1.date }
        }
        return activity
    }
}
