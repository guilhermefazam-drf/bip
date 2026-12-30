import Foundation
import Testing

@testable import DrIslandCore

@Suite struct SprintHeadlineTests {
    private let pt = Locale(identifier: "pt_PT")
    private let pace = SprintPace(
        done: 18, scope: 33, behind: 4, forecastLeft: 7, workdaysLeft: 3, elapsedShare: 0.7, scopeAdded: 0)

    private func burndown(_ pace: SprintPace?, closed: Bool = false) -> SprintHeadline? {
        SprintHeadline.burndown(pace, unit: .points, closed: closed, locale: pt)
    }

    @Test func forecastWithWorkLeftWarns() {
        let h = burndown(pace)
        #expect(h?.title == "Sobram ~7 pts")
        #expect(h?.tone == .warning)
        #expect(h?.detail == "ao ritmo atual · 3 dias úteis · 55% feito")
    }

    @Test func forecastUnderHalfFinishesInTime() {
        var p = pace
        p.forecastLeft = 0.4
        p.workdaysLeft = 1
        p.scopeAdded = 2
        let h = burndown(p)
        #expect(h?.title == "Acaba a tempo")
        #expect(h?.tone == .good)
        #expect(h?.detail == "ao ritmo atual · 1 dia útil · 55% feito · +2 pts de âmbito")
    }

    @Test func closedSprintSaysWhatItFinished() {
        var p = pace
        p.forecastLeft = nil
        let h = burndown(p, closed: true)
        #expect(h?.title == "Fechou com 18 de 33 pts")
        #expect(h?.tone == .neutral)
        #expect(h?.detail == "55% feito")
    }

    @Test func endedButNotClosedSaysWhatIsMissing() {
        var p = pace
        p.forecastLeft = nil
        p.workdaysLeft = 0
        let h = burndown(p)
        #expect(h?.title == "Faltam 15 pts")
        #expect(h?.tone == .warning)
        #expect(h?.detail == "sprint terminada · 55% feito")
        p.done = 33
        #expect(burndown(p)?.title == "Tudo feito")
        #expect(burndown(p)?.tone == .good)
    }

    @Test func noBurndownSentenceWithoutScope() {
        var p = pace
        p.scope = 0
        #expect(burndown(p) == nil)
        #expect(burndown(nil) == nil)
    }

    private func flow(flagged: Int, stuck: Int, rows: Bool = true) -> SprintHeadline? {
        let all = [
            FlowStatusRow(id: "1", name: "Por fazer", category: "new", amount: 7, medianDays: nil),
            FlowStatusRow(id: "2", name: "Em curso", category: "indeterminate", amount: 8, medianDays: nil),
            FlowStatusRow(id: "3", name: "Concluído", category: "done", amount: 18, medianDays: nil),
        ]
        var result = FlowResult(rows: rows ? all : [], stuck: [], flaggedOpen: flagged)
        result.stuckUnflagged = stuck
        return SprintHeadline.flow(result, unit: .points, locale: pt)
    }

    @Test func flowCountsBlockedAndStuck() {
        #expect(flow(flagged: 1, stuck: 2)?.title == "1 bloqueada · 2 paradas")
        #expect(flow(flagged: 1, stuck: 2)?.tone == .critical)
        #expect(flow(flagged: 2, stuck: 0)?.title == "2 bloqueadas")
        #expect(flow(flagged: 0, stuck: 1)?.title == "1 parada")
        #expect(flow(flagged: 0, stuck: 1)?.tone == .warning)
        #expect(flow(flagged: 0, stuck: 1)?.detail == "8 pts em curso · 7 por fazer · 18 feitos")
        #expect(flow(flagged: 0, stuck: 0)?.title == "Nada parado")
        #expect(flow(flagged: 0, stuck: 0)?.tone == .good)
        #expect(flow(flagged: 0, stuck: 0, rows: false) == nil)
    }

    private func bugs(created: Int, resolved: Int, open: Int = 14, median: Double? = 3.5) -> SprintHeadline {
        var weeks = (0..<8).map { BugWeek(start: Date(timeIntervalSince1970: Double($0) * 604_800), created: 0, resolved: 0) }
        weeks[0].created = created
        weeks[0].resolved = resolved
        return SprintHeadline.bugs(BugResult(weeks: weeks, openNow: open, medianDaysToResolve: median), locale: pt)
    }

    @Test func bugsSayWhetherTheyPileUp() {
        let up = bugs(created: 32, resolved: 26)
        #expect(up.title == "+6 em 8 semanas")
        #expect(up.tone == .warning)
        #expect(up.detail == "14 abertos · 32 criados, 26 resolvidos · mediana 3,5 d")
        let down = bugs(created: 26, resolved: 30, open: 1, median: nil)
        #expect(down.title == "\u{2212}4 em 8 semanas")
        #expect(down.tone == .good)
        #expect(down.detail == "1 aberto · 26 criados, 30 resolvidos")
        #expect(bugs(created: 5, resolved: 5).title == "Em equilíbrio")
        #expect(bugs(created: 5, resolved: 5).tone == .neutral)
    }

    private func sprint(_ id: Int, planned: Double, completed: Double) -> VelocitySprint {
        VelocitySprint(id: id, name: "S\(id)", planned: planned, completed: completed, added: 0)
    }

    @Test func velocitySaysWhatFits() {
        let five = VelocityResult(sprints: (1...5).map { sprint($0, planned: 30, completed: 26) }, averageCompleted: 23.6)
        let h = SprintHeadline.velocity(five, unit: .points, locale: pt)
        #expect(h?.title == "Cabem ~24 pts")
        #expect(h?.tone == .neutral)
        #expect(h?.detail == "média das últimas 5 · cumpre 87% do plano")
        let one = VelocityResult(sprints: [sprint(1, planned: 0, completed: 4)], averageCompleted: 4)
        #expect(SprintHeadline.velocity(one, unit: .tasks, locale: pt)?.detail == "média da última sprint")
        #expect(SprintHeadline.velocity(VelocityResult(sprints: [], averageCompleted: 0), unit: .points) == nil)
    }
}
