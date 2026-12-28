import Foundation
import Testing

@testable import DrIslandCore

@Suite struct ContainerRuntimeTests {
    @Test func isKnownByItsSocket() {
        #expect(
            ContainerRuntime.detect(message: "dial unix /Users/eu/.orbstack/run/docker.sock: connect: no such file", cli: "") == .orbStack)
        #expect(ContainerRuntime.detect(message: "at unix:///Users/eu/.docker/run/docker.sock", cli: "") == .dockerDesktop)
        #expect(ContainerRuntime.detect(message: "at unix:///Users/eu/.colima/default/docker.sock", cli: "") == .colima)
        #expect(ContainerRuntime.detect(message: "at unix:///Users/eu/.rd/docker.sock", cli: "") == .rancherDesktop)
        #expect(ContainerRuntime.detect(message: "at unix:///Users/eu/.local/share/containers/podman/podman.sock", cli: "") == .podman)
    }

    /// The shared socket names nobody: the app the command line came from decides.
    @Test func elseByItsCommandLine() {
        let message = "at unix:///var/run/docker.sock"
        #expect(ContainerRuntime.detect(message: message, cli: "/Applications/OrbStack.app/Contents/MacOS/xbin/docker-tools") == .orbStack)
        #expect(ContainerRuntime.detect(message: message, cli: "/Applications/Docker.app/Contents/Resources/bin/docker") == .dockerDesktop)
        #expect(ContainerRuntime.detect(message: message, cli: "/opt/homebrew/Cellar/docker/29/bin/docker") == .unknown)
    }

    /// Which app the shortcut opens before anything went wrong.
    @Test func theChosenOneIsTheCurrentOne() {
        let config = Data(#"{"currentContext":"orbstack"}"#.utf8)
        #expect(ContainerRuntime.current(choice: .dockerDesktop, config: config, cli: "") == .dockerDesktop)
        #expect(ContainerRuntime.current(choice: .automatic, config: config, cli: "/Applications/Docker.app/docker") == .orbStack)
    }

    @Test func automaticFollowsTheActiveContext() {
        func current(_ context: String) -> ContainerRuntime {
            .current(choice: .automatic, config: Data(#"{"currentContext":"\#(context)"}"#.utf8), cli: "/x/docker")
        }
        #expect(current("desktop-linux") == .dockerDesktop)
        #expect(current("rancher-desktop") == .rancherDesktop)
        #expect(current("colima") == .colima)
        #expect(current("colima-work") == .colima)
        #expect(current("my-server") == .unknown)
    }

    @Test func withoutAContextTheCommandLineDecides() {
        let orb = "/Applications/OrbStack.app/Contents/MacOS/xbin/docker-tools"
        for config in [nil, Data("{}".utf8), Data("junk".utf8), Data(#"{"currentContext":"default"}"#.utf8)] {
            #expect(ContainerRuntime.current(choice: .automatic, config: config, cli: orb) == .orbStack)
        }
    }

    @Test func everyoneHasATitle() {
        #expect(ContainerRuntime.orbStack.title == "OrbStack")
        #expect(ContainerRuntime.unknown.title == "Docker")
        #expect(ContainerRuntime.unknown.bundleID == nil)
        #expect(ContainerRuntime.colima.bundleID == nil)
        #expect(ContainerRuntime.colima.startCommand == "colima start")
    }
}
