import Foundation

/// The conclusions of the insight cards.
extension SprintHeadline {
    public static func goal(_ goal: SprintInsights.Goal) -> SprintHeadline {
        guard goal.total > 0 else {
            return SprintHeadline(title: "Sem objetivo marcado", detail: "tasks com a label Sprint_Goal", tone: .neutral)
        }
        return SprintHeadline(
            title: "\(goal.done.count) de \(goal.total) feitas",
            detail: "\(goal.inProgress.count) em curso · \(goal.notStarted.count) por fazer · \(goal.blocked.count) "
                + (goal.blocked.count == 1 ? "bloqueada" : "bloqueadas"),
            tone: !goal.blocked.isEmpty ? .critical : goal.done.count == goal.total ? .good : .neutral)
    }

    public static func scope(_ scope: SprintInsights.Scope, unit: MetricUnit, locale: Locale = .current) -> SprintHeadline {
        let u = unit == .points ? "pts" : "tasks"
        let planned = "planeados \(SprintNumber.format(scope.planned, locale: locale)) \(u)"
        guard !scope.items.isEmpty else { return SprintHeadline(title: "Sem entradas", detail: planned, tone: .good) }
        let count = scope.items.count == 1 ? "1 task entrou" : "\(scope.items.count) tasks entraram"
        // Tasks without points add nothing to the total: the count says more than «+0».
        let title = scope.added > 0 ? "+\(SprintNumber.format(scope.added, locale: locale)) \(u)" : count
        return SprintHeadline(title: title, detail: scope.added > 0 ? "\(count) · \(planned)" : "sem pontos · \(planned)", tone: .warning)
    }

    public static func waits(_ waits: [SprintInsights.Wait], locale: Locale = .current) -> SprintHeadline? {
        guard let worst = waits.first else { return nil }
        return SprintHeadline(
            title: worst.name, detail: "onde se espera mais: \(SprintNumber.format(worst.days, locale: locale)) d em mediana",
            tone: .neutral)
    }

    public static func cycles(_ cycles: [SprintInsights.Cycle], locale: Locale = .current) -> SprintHeadline? {
        guard let last = cycles.last else { return nil }
        let title = "\(SprintNumber.format(last.days, locale: locale)) dias"
        let earlier = cycles.dropLast().map(\.days)
        guard !earlier.isEmpty else { return SprintHeadline(title: title, detail: "do início ao fim, em mediana", tone: .neutral) }
        let before = earlier.reduce(0, +) / Double(earlier.count)
        // Half a day either way is noise.
        let trend = last.days > before + 0.5 ? "a piorar" : last.days < before - 0.5 ? "a melhorar" : "estável"
        return SprintHeadline(
            title: title, detail: "\(trend) · antes \(SprintNumber.format(before, locale: locale)) d",
            tone: trend == "a piorar" ? .warning : trend == "a melhorar" ? .good : .neutral)
    }

    public static func repeaters(_ repeaters: [SprintInsights.Repeater]) -> SprintHeadline {
        SprintHeadline(
            title: repeaters.isEmpty ? "Nenhuma" : repeaters.count == 1 ? "1 task" : "\(repeaters.count) tasks",
            detail: "já passaram por \(SprintInsights.repeatingAfter) ou mais sprints", tone: repeaters.isEmpty ? .good : .warning)
    }

    public static func hygiene(_ hygiene: SprintInsights.Hygiene) -> SprintHeadline {
        let total = hygiene.unestimated.count + hygiene.big.count + hygiene.longBlocked.count
        return SprintHeadline(
            title: hygiene.isClean ? "Tudo em ordem" : "\(total) a arrumar",
            detail: "tasks abertas", tone: hygiene.isClean ? .good : .warning)
    }

    public static func bugAging(over14: Int, over30: Int) -> SprintHeadline {
        SprintHeadline(
            title: over30 > 0 ? "\(over30) há mais de 30 d" : over14 > 0 ? "\(over14) há mais de 14 d" : "Nenhum antigo",
            detail: "bugs abertos deste board", tone: over30 > 0 ? .critical : over14 > 0 ? .warning : .good)
    }
}
