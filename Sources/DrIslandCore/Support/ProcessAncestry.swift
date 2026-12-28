/// Climbs from a process to the ones that started it.
public enum ProcessAncestry {
    /// The closest one, from `pid` itself up, that `match` recognises. Stops at the top, at one that already exited and at a
    /// loop: while it climbs, a process may exit and its number go to another.
    public static func closest<Match>(to pid: Int32, parent: (Int32) -> Int32?, match: (Int32) -> Match?) -> Match? {
        var visited: Set<Int32> = []
        var next: Int32? = pid
        while let current = next, current > 1, visited.insert(current).inserted {
            if let found = match(current) { return found }
            next = parent(current)
        }
        return nil
    }
}
