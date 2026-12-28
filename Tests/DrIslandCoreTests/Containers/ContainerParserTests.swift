import Testing

@testable import DrIslandCore

@Suite struct ContainerParserTests {
    private func line(
        id: String = "331288a628aa", name: String = "shop-api", state: String = "running", status: String = "Up 6 minutes",
        project: String = "shop", service: String = "api", oneOff: String = "False", dependsOn: String = "", ports: String = ""
    ) -> String {
        [id, name, state, status, project, service, oneOff, dependsOn, ports].joined(separator: "\t")
    }

    @Test func readsARunningComposeService() throws {
        let text = line(status: "Up 6 minutes (healthy)", ports: "0.0.0.0:4203->4203/tcp, [::]:4203->4203/tcp")
        let container = try #require(ContainerParser.parse(text).first)
        #expect(container.id == "331288a628aa")
        #expect(container.name == "shop-api")
        #expect(container.project == "shop")
        #expect(container.service == "api")
        #expect(container.state == .running)
        #expect(container.health == .healthy)
        #expect(container.ports == [4203])
        #expect(container.exitCode == nil)
    }

    @Test func aContainerOutsideComposeHasNoProject() throws {
        let container = try #require(ContainerParser.parse(line(project: "", service: "", oneOff: "")).first)
        #expect(container.project == nil)
        #expect(container.service == nil)
        #expect(container.title == "shop-api")
    }

    @Test func readsTheHealthFromTheStatus() {
        let statuses = ["Up 2 seconds (health: starting)", "Up 1 hour (unhealthy)", "Up 1 hour (healthy)", "Up 1 hour"]
        let found = ContainerParser.parse(statuses.map { line(status: $0) }.joined(separator: "\n")).map(\.health)
        #expect(found == [.starting, .unhealthy, .healthy, .none])
    }

    @Test func readsTheExitCode() {
        let text = [
            line(state: "exited", status: "Exited (143) 7 minutes ago"), line(state: "exited", status: "Exited (0) 7 minutes ago"),
            line(state: "created", status: "Created"),
        ].joined(separator: "\n")
        #expect(ContainerParser.parse(text).map(\.exitCode) == [143, 0, nil])
        #expect(ContainerParser.parse(text).map(\.state) == [.exited, .exited, .created])
    }

    @Test func publishedPortsOnceAndInOrder() {
        #expect(
            ContainerParser.ports("0.0.0.0:88->88/tcp, [::]:88->88/tcp, 80/tcp, 0.0.0.0:90->90/tcp, [::]:90->90/tcp") == [88, 90])
        #expect(ContainerParser.ports("33060/tcp, 0.0.0.0:3310->3306/tcp, :::3310->3306/tcp") == [3310])
        #expect(ContainerParser.ports("9000-9001/tcp").isEmpty)
        #expect(ContainerParser.ports("").isEmpty)
    }

    @Test func aPublishedRangeIsEveryPort() {
        #expect(ContainerParser.ports("0.0.0.0:9000-9002->9000-9002/tcp") == [9000, 9001, 9002])
        #expect(ContainerParser.ports("0.0.0.0:9002-9000->9002-9000/tcp").isEmpty)
    }

    @Test func udpPortsAreNotLinks() {
        #expect(ContainerParser.ports("0.0.0.0:53->53/udp, 0.0.0.0:8053->80/tcp") == [8053])
    }

    @Test func aServiceOthersWaitToCompleteIsAJob() {
        let text = [
            line(
                id: "a1", name: "e-app-1", service: "app",
                dependsOn: "migrate:service_completed_successfully:false,db:service_healthy:false"),
            line(id: "a2", name: "e-migrate-1", state: "exited", status: "Exited (0) 1 minute ago", service: "migrate"),
            line(id: "a3", name: "e-db-1", service: "db"),
            // The same service name in another project is not a job.
            line(id: "a4", name: "o-migrate-1", state: "exited", status: "Exited (0) 1 minute ago", project: "other", service: "migrate"),
        ].joined(separator: "\n")
        #expect(ContainerParser.parse(text).filter(\.isJob).map(\.id) == ["a2"])
    }

    @Test func aStoppedOneOffIsLeftOut() {
        let text = [
            line(id: "a1", state: "exited", status: "Exited (0) 1 minute ago", oneOff: "True"), line(id: "a2", oneOff: "True"),
        ].joined(separator: "\n")
        #expect(ContainerParser.parse(text).map(\.id) == ["a2"])
    }

    @Test func skipsLinesItCannotRead() {
        #expect(ContainerParser.parse("").isEmpty)
        #expect(ContainerParser.parse("WARNING: something\n\n" + line(id: "a1")).map(\.id) == ["a1"])
        #expect(ContainerParser.parse(line(state: "teleporting")).map(\.state) == [.unknown])
    }

    /// `json .` and `.Size` make Docker measure every container's disk, which is slow.
    @Test func theFormatAsksOnlyForWhatIsRead() {
        #expect(!ContainerParser.format.contains("json"))
        #expect(!ContainerParser.format.contains("Size"))
        #expect(ContainerParser.format.components(separatedBy: "\t").count == 9)
    }
}
