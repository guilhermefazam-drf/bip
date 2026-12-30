import Foundation

/// The conclusion each «Gestão» card states above its chart: a short sentence, the detail under it and how it reads.
public struct SprintHeadline: Equatable, Sendable {
    public enum Tone: Sendable { case neutral, good, warning, critical }

    public var title: String
    public var detail: String
    public var tone: Tone

    public init(title: String, detail: String, tone: Tone) {
        self.title = title; self.detail = detail; self.tone = tone
    }

    public static func burndown(_ pace: SprintPace?, unit: MetricUnit, closed: Bool, locale: Locale = .current) -> SprintHeadline? {
        guard let pace, pace.scope > 0 else { return nil }
        let u = name(unit)
        func number(_ value: Double) -> String { SprintNumber.format(value, locale: locale) }
        let done = "\(Int((pace.doneShare * 100).rounded()))% feito"
        let scope = pace.scopeAdded >= 0.5 ? "+\(number(pace.scopeAdded)) \(u) de âmbito" : nil

        if closed {
            return SprintHeadline(
                title: "Fechou com \(number(pace.done)) de \(number(pace.scope)) \(u)", detail: join([done, scope]), tone: .neutral)
        }
        guard let left = pace.forecastLeft else {
            let missing = pace.scope - pace.done
            return SprintHeadline(
                title: missing >= 0.5 ? "Faltam \(number(missing)) \(u)" : "Tudo feito",
                detail: join(["sprint terminada", done, scope]), tone: missing >= 0.5 ? .warning : .good)
        }
        let days = pace.workdaysLeft == 1 ? "1 dia útil" : "\(pace.workdaysLeft) dias úteis"
        return SprintHeadline(
            title: left < 0.5 ? "Acaba a tempo" : "Sobram ~\(number(left.rounded())) \(u)",
            detail: join(["ao ritmo atual", days, done, scope]), tone: left < 0.5 ? .good : .warning)
    }

    public static func flow(_ result: FlowResult, unit: MetricUnit, locale: Locale = .current) -> SprintHeadline? {
        guard !result.rows.isEmpty else { return nil }
        func amount(_ category: String) -> String {
            SprintNumber.format(result.rows.filter { $0.category == category }.map(\.amount).reduce(0, +), locale: locale)
        }
        let flagged = result.flaggedOpen, stuck = result.stuckUnflagged
        let parts = [
            flagged > 0 ? "\(flagged) \(flagged == 1 ? "bloqueada" : "bloqueadas")" : nil,
            stuck > 0 ? "\(stuck) \(stuck == 1 ? "parada" : "paradas")" : nil,
        ]
        let title = join(parts)
        return SprintHeadline(
            title: title.isEmpty ? "Nada parado" : title,
            detail: join([
                "\(amount("indeterminate")) \(name(unit)) em curso", "\(amount("new")) por fazer", "\(amount("done")) feitos",
            ]),
            tone: flagged > 0 ? .critical : (stuck > 0 ? .warning : .good))
    }

    public static func bugs(_ result: BugResult, locale: Locale = .current) -> SprintHeadline {
        let created = result.weeks.map(\.created).reduce(0, +), resolved = result.weeks.map(\.resolved).reduce(0, +)
        let balance = created - resolved
        let span = "em \(result.weeks.count) semanas"
        let median = result.medianDaysToResolve.map { "mediana \(SprintNumber.format($0, locale: locale)) d" }
        return SprintHeadline(
            title: balance == 0 ? "Em equilíbrio" : "\(balance > 0 ? "+" : "\u{2212}")\(abs(balance)) \(span)",
            detail: join([
                "\(result.openNow) \(result.openNow == 1 ? "aberto" : "abertos")", "\(created) criados, \(resolved) resolvidos", median,
            ]),
            tone: balance > 0 ? .warning : (balance < 0 ? .good : .neutral))
    }

    public static func velocity(_ result: VelocityResult, unit: MetricUnit, locale: Locale = .current) -> SprintHeadline? {
        guard !result.sprints.isEmpty else { return nil }
        let count = result.sprints.count
        let planned = result.sprints.map(\.planned).reduce(0, +)
        let met = planned > 0 ? "cumpre \(Int((result.sprints.map(\.completed).reduce(0, +) / planned * 100).rounded()))% do plano" : nil
        return SprintHeadline(
            title: "Cabem ~\(SprintNumber.format(result.averageCompleted.rounded(), locale: locale)) \(name(unit))",
            detail: join([count == 1 ? "média da última sprint" : "média das últimas \(count)", met]),
            tone: .neutral)
    }

    private static func name(_ unit: MetricUnit) -> String { unit == .points ? "pts" : "tasks" }
    private static func join(_ parts: [String?]) -> String { parts.compactMap { $0 }.joined(separator: " · ") }
}
