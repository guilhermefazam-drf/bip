import Testing

@testable import DrIslandCore

@Suite struct ContainerProjectTests {
    private func container(
        _ name: String, _ project: String? = "shop", state: Container.State = .running, health: Container.Health = .none,
        exitCode: Int? = nil, isJob: Bool = false
    ) -> Container {
        Container(
            id: name, name: name, project: project, service: project == nil ? nil : name, state: state, health: health, exitCode: exitCode,
            ports: [], isJob: isJob)
    }

    private func only(_ containers: [Container]) -> ContainerProject { ContainerProject.group(containers)[0] }

    @Test func activeProjectsFirstThenByNameWithTheLooseOnesLast() {
        let projects = ContainerProject.group([
            container("x", "zeta"), container("y", "Alfa"), container("solto", nil), container("z", "beta", state: .exited),
            container("w", "alfa-parado", state: .exited),
        ])
        #expect(projects.map(\.name) == ["Alfa", "zeta", "Outros", "alfa-parado", "beta"])
    }

    @Test func servicesAreSortedByTitle() {
        #expect(
            only([container("web"), container("api"), container("db10"), container("db2")]).containers.map(\.name) == [
                "api", "db2", "db10", "web",
            ])
    }

    @Test func looseContainersCannotBeControlledTogether() {
        #expect(only([container("solto", nil)]).target == nil)
        #expect(only([container("api")]).target == .project("shop"))
    }

    /// A Compose project called like the loose group keeps its own row.
    @Test func aProjectNamedOutrosIsNotTheLooseGroup() {
        let projects = ContainerProject.group([container("a", "Outros"), container("b", nil)])
        #expect(projects.count == 2)
        #expect(Set(projects.map(\.id)).count == 2)
    }

    @Test func countsWhatRuns() {
        let project = only([container("api"), container("db", state: .exited, exitCode: 0)])
        #expect(project.running == 1)
        #expect(project.total == 2)
    }

    @Test func aJobThatEndedWellDoesNotCount() {
        let done = only([container("api"), container("migrate", state: .exited, exitCode: 0, isJob: true)])
        #expect(done.running == 1 && done.total == 1)
        #expect(done.tone == .running)
        let failed = only([container("api"), container("migrate", state: .exited, exitCode: 1, isJob: true)])
        #expect(failed.running == 1 && failed.total == 2)
        #expect(failed.tone == .attention)
    }

    @Test func aProjectOfFinishedJobsStillCountsThem() {
        let project = only([container("migrate", state: .exited, exitCode: 0, isJob: true)])
        #expect(project.running == 0 && project.total == 1)
        #expect(project.tone == .stopped)
    }

    @Test func toneIsTheWorstOfWhatRuns() {
        #expect(only([container("a"), container("b", health: .healthy)]).tone == .running)
        #expect(only([container("a"), container("b", health: .starting)]).tone == .attention)
        #expect(only([container("a"), container("b", state: .restarting)]).tone == .attention)
        #expect(only([container("a"), container("b", state: .paused)]).tone == .attention)
        #expect(only([container("a", health: .starting), container("b", health: .unhealthy)]).tone == .failing)
        // The last health of a stopped container says nothing about now.
        #expect(only([container("a", state: .exited, health: .unhealthy)]).tone == .stopped)
    }

    @Test func actionsFollowTheState() {
        #expect(container("a").actions == [.restart, .stop])
        #expect(container("a", state: .paused).actions == [.restart, .stop])
        #expect(container("a", state: .exited).actions == [.start])
        #expect(container("a", state: .created).actions == [.start])
        #expect(container("a", state: .removing).actions.isEmpty)
        #expect(container("a", state: .dead).actions.isEmpty)
        #expect(only([container("a"), container("b")]).actions == [.restart, .stop])
        #expect(only([container("a"), container("b", state: .exited)]).actions == [.start, .stop])
        #expect(only([container("a", state: .exited)]).actions == [.start])
        #expect(only([container("a", nil)]).actions.isEmpty)
    }
}
