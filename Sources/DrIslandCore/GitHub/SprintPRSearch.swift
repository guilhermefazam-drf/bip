import Foundation

/// The search behind the sprint's review queue: everyone's PRs in the scope, filtered here by the sprint's task keys
/// (asking GitHub key by key would run into its search limits). Only a GraphQL `query`, run through `GitHubClient.run`.
public enum SprintPRSearch {
    public enum Kind: Equatable, Sendable {
        /// Open PRs that are not drafts.
        case open
        /// Every PR opened in that time (nil = until now), for the time until the first review.
        case created(since: Date, until: Date?)
    }

    static let pageSize = 100
    /// Beyond this many pages the list is reported as incomplete.
    static let maxPages = 3

    /// The settings' scope as search qualifiers; without one, the owners of the repositories the app already sees. Nil
    /// when there is neither: a search of all of GitHub would say nothing about the team.
    public static func qualifiers(scope: String, knownRepositories: [String]) -> String? {
        let own = GitHubClient.scopeQualifiers(scope)
        if !own.isEmpty { return own }
        let owners = Set(knownRepositories.compactMap { $0.split(separator: "/").first.map(String.init) })
        let found = GitHubClient.scopeQualifiers(owners.sorted().joined(separator: ","))
        return found.isEmpty ? nil : found
    }

    static func arguments(_ kind: Kind, qualifiers: String, after: String?) -> [String] {
        let filter: String
        // Oldest first for the queue: cut short, what is left out is what has waited least.
        var sort = "created-asc"
        switch kind {
        case .open: filter = "is:pr is:open draft:false archived:false"
        case .created(let since, let until):
            func day(_ date: Date) -> String { date.formatted(.iso8601.year().month().day()) }
            filter = "is:pr archived:false created:" + (until.map { "\(day(since))..\(day($0))" } ?? ">=\(day(since))")
            sort = "updated-desc"
        }
        let query = """
            query($q:String!,$n:Int!,$after:String){ search(query:$q,type:ISSUE,first:$n,after:$after){
              pageInfo{hasNextPage endCursor}
              nodes{ ...on PullRequest{
                number title url isDraft createdAt reviewDecision
                author{login} repository{nameWithOwner}
                latestOpinionatedReviews(first:30){nodes{state author{login}}}
                reviews(first:30){nodes{submittedAt author{__typename login}}}
                timelineItems(first:30,itemTypes:[REVIEW_REQUESTED_EVENT]){nodes{...on ReviewRequestedEvent{createdAt}}}
              }}
            }}
            """
        var args = ["api", "graphql", "-f", "q=\(filter) sort:\(sort) \(qualifiers)", "-F", "n=\(pageSize)"]
        if let after { args += ["-f", "after=\(after)"] }
        return args + ["-f", "query=\(query)"]
    }

    static func parse(_ data: Data) throws -> (prs: [SprintPR], next: String?) {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let search = (root["data"] as? [String: Any])?["search"] as? [String: Any],
            let nodes = search["nodes"] as? [[String: Any]]
        else { throw GitHubError.invalidResponse }
        let info = search["pageInfo"] as? [String: Any]
        let next = info?["hasNextPage"] as? Bool == true ? info?["endCursor"] as? String : nil
        return (nodes.compactMap(pullRequest), next)
    }

    private static func pullRequest(_ node: [String: Any]) -> SprintPR? {
        func list(_ key: String) -> [[String: Any]] { (node[key] as? [String: Any])?["nodes"] as? [[String: Any]] ?? [] }
        func login(_ item: [String: Any]) -> String { ((item["author"] as? [String: Any])?["login"] as? String)?.lowercased() ?? "" }
        func date(_ value: Any?) -> Date? { (value as? String).flatMap(SprintParser.parseDate) }
        guard let number = node["number"] as? Int, let title = node["title"] as? String,
            let url = (node["url"] as? String).flatMap(URL.init(string:)), let created = date(node["createdAt"])
        else { return nil }
        let author = login(node)
        func isBot(_ item: [String: Any]) -> Bool { (item["author"] as? [String: Any])?["__typename"] as? String == "Bot" }
        let first = list("reviews")
            .filter { !login($0).isEmpty && login($0) != author && !isBot($0) && !ApprovalRule.isCodeRabbit(login($0)) }
            .compactMap { date($0["submittedAt"]) }.min()
        return SprintPR(
            number: number, title: title, url: url,
            repository: (node["repository"] as? [String: Any])?["nameWithOwner"] as? String ?? "",
            isDraft: node["isDraft"] as? Bool ?? false, createdAt: created,
            requests: list("timelineItems").compactMap { date($0["createdAt"]) }.sorted(), firstHumanReview: first,
            tally: GitHubParser.approvalTally(node),
            changesRequested: list("latestOpinionatedReviews").contains { $0["state"] as? String == "CHANGES_REQUESTED" })
    }
}

extension GitHubClient {
    /// Every page of one sprint search, up to `SprintPRSearch.maxPages`; `truncated` when there was more.
    public func fetchSprintPRs(
        _ options: Options, kind: SprintPRSearch.Kind, qualifiers: String
    ) async throws -> (prs: [SprintPR], truncated: Bool) {
        guard let gh = Self.locateGh(override: options.ghPath) else { throw GitHubError.notInstalled }
        let token = options.token
        var prs: [SprintPR] = []
        var cursor: String?
        for _ in 0..<SprintPRSearch.maxPages {
            try Task.checkCancellation()
            let arguments = SprintPRSearch.arguments(kind, qualifiers: qualifiers, after: cursor)
            let data = try await Task.detached { try Self.run(gh, arguments, token: token) }.value
            let page = try SprintPRSearch.parse(data)
            prs += page.prs
            cursor = page.next
            if cursor == nil { return (prs, false) }
        }
        return (prs, true)
    }
}
