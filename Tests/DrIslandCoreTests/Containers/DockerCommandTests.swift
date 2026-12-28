import Testing

@testable import DrIslandCore

@Suite struct DockerCommandTests {
    @Test func listsEveryContainer() throws {
        #expect(try DockerCommand.list.arguments() == ["ps", "--all", "--format", ContainerParser.format])
    }

    @Test func actsOnOneContainer() throws {
        #expect(try DockerCommand.run(.stop, .container(id: "331288a628aa")).arguments() == ["stop", "331288a628aa"])
        #expect(try DockerCommand.run(.start, .container(id: "331288a628aa")).arguments() == ["start", "331288a628aa"])
    }

    @Test func actsOnAProjectThroughCompose() throws {
        #expect(
            try DockerCommand.run(.restart, .project("request_stack")).arguments() == [
                "compose", "--project-name", "request_stack", "restart",
            ])
    }

    /// Whatever the list says, nothing but these verbs ever reaches Docker.
    @Test func onlyHarmlessVerbsExist() throws {
        for action in ContainerAction.allCases {
            #expect(["start", "stop", "restart"].contains(try DockerCommand.run(action, .container(id: "a1")).arguments()[0]))
            #expect(["start", "stop", "restart"].contains(try DockerCommand.run(action, .project("a1")).arguments().last))
        }
    }

    @Test(arguments: ["", "--help", "-f", "a1 b2", "shop-api", "a1;rm", "A1", "../a1"])
    func refusesAnIdThatIsNotOne(id: String) {
        #expect(throws: ContainersError.refused(id)) { try DockerCommand.run(.stop, .container(id: id)).arguments() }
    }

    @Test(arguments: ["", "--help", "-p", "_shop", "shop web", "Shop", "shop/web", "shop\n"])
    func refusesAProjectNameComposeWouldNotTake(name: String) {
        #expect(throws: ContainersError.refused(name)) { try DockerCommand.run(.stop, .project(name)).arguments() }
    }
}
