/// When the header's bell swings: an alert arrives in the open island, or the island opens with alerts not read yet.
public enum BellRing {
    /// What the bell is showing: nothing while the island is closed, so that opening it counts as the alerts arriving.
    public static func seen(unread: Int, open: Bool) -> Int { open ? unread : 0 }

    public static func rings(from previous: Int, to seen: Int, reduceMotion: Bool) -> Bool {
        !reduceMotion && seen > previous
    }
}
