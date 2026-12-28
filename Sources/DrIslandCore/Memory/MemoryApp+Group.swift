extension MemoryApp {
    /// The apps behind a reading. `previous` and `elapsed` (seconds between the two readings) give the CPU.
    public static func group(_ samples: [ProcessSample], previous: [ProcessSample], elapsed: Double, ownPID: Int32) -> [MemoryApp] {
        let parents = Dictionary(samples.map { ($0.identity.pid, $0.parent) }, uniquingKeysWith: { first, _ in first })
        let before = Dictionary(previous.map { ($0.identity, $0.cpuTime) }, uniquingKeysWith: { first, _ in first })
        var groups: [Owner: [ProcessSample]] = [:]
        for sample in samples where !sample.path.isEmpty {
            groups[isOwn(sample.identity.pid, parents: parents, ownPID: ownPID) ? .island : owner(of: sample), default: []].append(sample)
        }
        return groups.map { owner, members in
            let main = owner.bundlePath.map { $0 + "/Contents/MacOS/" }
            let ordered = members.sorted {
                let a = main.map($0.path.hasPrefix) ?? false, b = main.map($1.path.hasPrefix) ?? false
                return a == b ? $0.identity.pid < $1.identity.pid : a
            }
            var used: UInt64 = 0
            for member in members {
                if let old = before[member.identity], member.cpuTime > old { used += member.cpuTime - old }
            }
            return MemoryApp(
                id: owner.id, name: owner.name, bundlePath: owner.bundlePath, processes: ordered.map(\.identity),
                footprint: members.reduce(0) { $0 + $1.footprint },
                cpu: previous.isEmpty || elapsed <= 0 ? nil : Double(used) / (elapsed * 1e9) * 100,
                pausedCount: members.count(where: \.isStopped),
                protection: owner.isProtected ? .all : members.contains(where: \.interceptsInput) ? .pause : .none)
        }
    }

    private struct Owner: Hashable {
        let id: String
        let name: String
        var bundlePath: String?
        var isProtected = false

        static let island = Owner(id: "dr-island", name: "Dr Island", isProtected: true)
    }

    /// This app or something it started (`gh`, `docker`, the Now Playing helper).
    private static func isOwn(_ pid: Int32, parents: [Int32: Int32], ownPID: Int32) -> Bool {
        var current = pid
        for _ in 0..<32 {
            if current == ownPID { return true }
            guard let parent = parents[current], parent > 1 else { return false }
            current = parent
        }
        return false
    }

    private static func owner(of sample: ProcessSample) -> Owner {
        var path = sample.path
        // A web page runs in a macOS process outside its browser.
        if let browser = sample.responsiblePath, fileName(path).hasPrefix("com.apple.WebKit.") { path = browser }
        let parts = path.split(separator: "/").map(String.init)
        if parts.last == "claude" || path.contains("/claude/versions/") { return Owner(id: "claude-code", name: "Claude Code") }
        let isProtected = isSystem(path) || parts.last == "DrIsland"
        if let index = parts.firstIndex(where: { $0.hasSuffix(".app") }) {
            let bundle = "/" + parts[...index].joined(separator: "/")
            return Owner(id: bundle, name: String(parts[index].dropLast(4)), bundlePath: bundle, isProtected: isProtected)
        }
        // The name alone is not enough: the user's `perl` is not the system's.
        let name = fileName(path)
        return Owner(id: isProtected ? "system:\(name)" : name, name: name, isProtected: isProtected)
    }

    private static func fileName(_ path: String) -> String { path.split(separator: "/").last.map(String.init) ?? path }

    /// Parts of macOS. The apps that come with it (Safari, Mail…) are like any other.
    private static func isSystem(_ path: String) -> Bool {
        if path.hasPrefix("/System/Volumes/Data/") || path.contains("/System/Applications/") { return false }
        return ["/System/", "/usr/libexec/", "/usr/sbin/", "/sbin/", "/Library/Apple/"].contains(where: path.hasPrefix)
    }
}
