/// Which monitors the island is switched off on, kept as a comma-separated list of stable screen ids.
public enum ScreenChoice {
    /// The list after the connected screen `id` is switched over, given the ones showing the island now. Screens that are
    /// not connected keep what they had.
    public static func toggling(_ id: String, connected: [String], shown: Set<String>, disabled: String) -> String {
        let now = shown.symmetricDifference([id])
        var off = Set(disabled.split(separator: ",").map(String.init))
        for screen in connected {
            if now.contains(screen) { off.remove(screen) } else { off.insert(screen) }
        }
        return off.sorted().joined(separator: ",")
    }
}
