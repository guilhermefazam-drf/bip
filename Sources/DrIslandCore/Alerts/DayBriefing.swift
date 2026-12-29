import Foundation

/// The day as a line of events («linha do tempo») and the digest of what changed since the user last looked («briefing»).
/// Both are views over the `AlertLog`; nothing here stores anything.
public enum DayBriefing {
    /// The earliest hour of the day the briefing opens by itself, so a late-night wake-up does not count as the morning.
    public static let autoFromHour = 5

    /// What happened today, oldest first, so it reads like a day.
    public static func timeline(_ entries: [AlertEntry], now: Date, calendar: Calendar = .current) -> [AlertEntry] {
        entries.filter { calendar.isDate($0.date, inSameDayAs: now) }.sorted { $0.date < $1.date }
    }

    /// How many entries fell in each hour (0–23) of `day`.
    public static func hourly(_ entries: [AlertEntry], day: Date, calendar: Calendar = .current) -> [Int] {
        var counts = Array(repeating: 0, count: 24)
        for entry in entries where calendar.isDate(entry.date, inSameDayAs: day) {
            counts[calendar.component(.hour, from: entry.date)] += 1
        }
        return counts
    }

    /// The hour with most entries (the earliest on a tie), or nil when the day is empty.
    public static func peakHour(_ counts: [Int]) -> Int? {
        guard let top = counts.max(), top > 0 else { return nil }
        return counts.firstIndex(of: top)
    }

    /// The hours a chart of `counts` should span: from the first activity (or `minStart`, whichever is earlier) up to `endHour`
    /// (the current hour today, 23 for a past day), never narrower than `minSpan` hours.
    public static func hourRange(_ counts: [Int], endHour: Int, minStart: Int = 8, minSpan: Int = 6) -> ClosedRange<Int> {
        let end = min(max(endHour, 0), 23)
        let first = counts.firstIndex { $0 > 0 } ?? minStart
        var start = min(first, minStart, end)
        if end - start < minSpan { start = max(0, end - minSpan) }
        if end - start < minSpan { return start...min(23, start + minSpan) }
        return start...end
    }

    /// Entries newer than `since`, newest first.
    public static func entries(_ entries: [AlertEntry], since: Date) -> [AlertEntry] {
        entries.filter { $0.date > since }.sorted { $0.date > $1.date }
    }

    /// How many events each PR or task had since then: the briefing shows one row for each, so the row says how many
    /// it stands for.
    public static func eventCounts(_ entries: [AlertEntry], since: Date) -> [String: Int] {
        Dictionary(self.entries(entries, since: since).map { ($0.prID, 1) }, uniquingKeysWith: +)
    }

    /// What the briefing lists: each PR or task noticed since then once, with its latest state, newest first. What counts
    /// as new is when the app noticed it (`date`): something that happened before the last look but was only read after
    /// it has not been seen. The order, and which state is the latest, go by when it happened.
    public static func digest(_ entries: [AlertEntry], since: Date) -> [AlertEntry] {
        var seen = Set<String>()
        return self.entries(entries, since: since)
            .enumerated().sorted { ($1.element.happenedAt, $0.offset) < ($0.element.happenedAt, $1.offset) }.map(\.element)
            .filter { seen.insert($0.prID).inserted }
    }

    /// When an entry happened: "09:05" today, "ontem 16:56", or with the day for older ones.
    public static func caption(_ entry: AlertEntry, now: Date, calendar: Calendar = .current) -> String {
        let date = entry.happenedAt
        var style = Date.FormatStyle(locale: Locale(identifier: "pt_PT"), calendar: calendar, timeZone: calendar.timeZone)
        let time = date.formatted(style.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
        if calendar.isDate(date, inSameDayAs: now) { return time }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return "ontem \(time)"
        }
        style = style.day().month(.abbreviated)
        return "\(date.formatted(style)) \(time)"
    }

    /// "3 PRs · 2 Jira": how many entries each source has, biggest first; empty when there are none.
    public static func summary(_ entries: [AlertEntry]) -> String {
        let counts = AlertEntry.Source.allCases.map { source in (source, entries.filter { $0.source == source }.count) }
        return counts.filter { $0.1 > 0 }
            .sorted { $0.1 > $1.1 }
            .map { "\($0.1) \($0.0.title)" }
            .joined(separator: " · ")
    }

    /// The daily briefing runs once per day, on the first refresh of the day: from `autoFromHour`, when it has not run
    /// since then and every source (`refreshes`, the last completed reading of each) has read again since then, so what
    /// changed overnight is already in the log. Relaunches, wakes and later readings never run it a second time.
    public static func isDailyDue(lastShown: Date?, refreshes: [Date], now: Date, calendar: Calendar = .current) -> Bool {
        guard let dayStart = calendar.date(bySettingHour: autoFromHour, minute: 0, second: 0, of: now), now >= dayStart else {
            return false
        }
        if let lastShown, lastShown >= dayStart { return false }
        return !refreshes.isEmpty && refreshes.allSatisfy { $0 >= dayStart }
    }

    /// Where the daily briefing counts from: the last time the island was seen, or the previous briefing if that is later,
    /// so it never repeats what was already on screen; the last 24 hours when there was neither. A look this morning
    /// counts only up to the day's start: the first readings were still arriving, and the briefing is what announces them.
    public static func dailySince(lastShown: Date?, lastSeen: Date?, now: Date, calendar: Calendar = .current) -> Date {
        let dayStart = calendar.date(bySettingHour: autoFromHour, minute: 0, second: 0, of: now) ?? now
        return [lastShown, lastSeen.map { min($0, dayStart) }].compactMap { $0 }.max() ?? now.addingTimeInterval(-86_400)
    }

    /// Where the «resumo» button counts from: the whole of today, and further back when the island has not been seen
    /// since before today. The last look alone is too recent: it moves every time the island closes.
    public static func manualSince(lastSeen: Date?, now: Date, calendar: Calendar = .current) -> Date {
        min(lastSeen ?? now.addingTimeInterval(-86_400), calendar.startOfDay(for: now))
    }

    /// "Hoje", "Desde ontem · 18:12", "Desde as 09:30", or the day for older ones.
    public static func sinceLabel(_ since: Date, now: Date, calendar: Calendar = .current) -> String {
        if since == calendar.startOfDay(for: now) { return "Hoje" }
        let time = since.formatted(.dateTime.hour().minute().locale(Locale(identifier: "pt_PT")))
        if calendar.isDate(since, inSameDayAs: now) { return "Desde as \(time)" }
        // Relative to `now`, not the wall clock (`isDateInYesterday` would ignore it).
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(since, inSameDayAs: yesterday) {
            return "Desde ontem · \(time)"
        }
        let day = since.formatted(.dateTime.day().month(.abbreviated).locale(Locale(identifier: "pt_PT")))
        return "Desde \(day) · \(time)"
    }
}
