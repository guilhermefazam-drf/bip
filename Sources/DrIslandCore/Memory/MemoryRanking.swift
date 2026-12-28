/// Which apps the memory card lists, and in what order.
public enum MemoryRanking {
    static let count = 5
    /// Apps that hold little memory but take a whole core: they slow the Mac down just the same.
    static let extraHeavy = 2

    /// `pinned`: the apps paused from the card, always there to be resumed. `holding`: the rows already on screen while the
    /// pointer is over them; they stay in place, so a click never lands on an app that just moved under it.
    public static func visible(_ apps: [MemoryApp], pinned: Set<String> = [], holding: [String] = []) -> [MemoryApp] {
        if !holding.isEmpty { return holding.compactMap { id in apps.first { $0.id == id } } }
        let byMemory = apps.sorted { $0.footprint == $1.footprint ? $0.id < $1.id : $0.footprint > $1.footprint }
        let top = byMemory.prefix(count)
        let rest = byMemory.dropFirst(count)
        let heavy = rest.filter { ($0.cpu ?? 0) >= MemoryApp.heavyCPU }.sorted { ($0.cpu ?? 0) > ($1.cpu ?? 0) }.prefix(extraHeavy)
        let extra = pinned.union(heavy.map(\.id))
        return top + rest.filter { extra.contains($0.id) }
    }
}
