import Testing

@testable import DrIslandCore

@Suite struct MemoryAppTests {
    private static let home = "/Users/ana"
    private static let chrome = "/Applications/Google Chrome.app"

    private func sample(
        _ pid: Int32, _ path: String, mb: UInt64 = 100, cpu: UInt64 = 0, parent: Int32 = 1, stopped: Bool = false, taps: Bool = false,
        responsible: String? = nil
    ) -> ProcessSample {
        ProcessSample(
            identity: ProcessIdentity(pid: pid, startedAt: UInt64(pid) * 10), parent: parent, path: path, footprint: mb << 20, cpuTime: cpu,
            isStopped: stopped, interceptsInput: taps, responsiblePath: responsible)
    }

    private func group(_ samples: [ProcessSample], since previous: [ProcessSample] = [], seconds: Double = 0) -> [MemoryApp] {
        MemoryApp.group(samples, previous: previous, elapsed: seconds, ownPID: 999)
    }

    @Test func helpersCountForTheAppTheyLiveIn() throws {
        let apps = group([
            sample(
                2, "\(Self.chrome)/Contents/Frameworks/X.framework/Helpers/Google Chrome Helper.app/Contents/MacOS/Google Chrome Helper",
                mb: 300),
            sample(1000, "\(Self.chrome)/Contents/MacOS/Google Chrome", mb: 200),
        ])
        let app = try #require(apps.first)
        #expect(apps.count == 1)
        #expect(app.id == Self.chrome)
        #expect(app.name == "Google Chrome")
        #expect(app.bundlePath == Self.chrome)
        #expect(app.footprint == 500 << 20)
        // The main process first: paused before its helpers, so it does not take them for hung.
        #expect(app.processes.map(\.pid) == [1000, 2])
        #expect(app.title == "Google Chrome")
    }

    @Test func looseProcessesAreJoinedByName() throws {
        let apps = group([
            sample(2, "\(Self.home)/a/v20/bin/node"), sample(3, "\(Self.home)/b/v24/bin/node"), sample(4, "/opt/homebrew/bin/php"),
        ])
        #expect(Set(apps.map(\.title)) == ["node · 2", "php"])
        #expect(apps.allSatisfy { $0.bundlePath == nil })
    }

    /// Claude Code runs from a file named after its version, or from a bundle inside the desktop app's folder.
    @Test func claudeCodeHasItsName() {
        let apps = group([
            sample(2, "\(Self.home)/.local/share/claude/versions/2.1.358"),
            sample(3, "\(Self.home)/Library/Application Support/Claude/claude-code/2.1.358/claude.app/Contents/MacOS/claude"),
            sample(4, "/Applications/Claude.app/Contents/MacOS/Claude"),
        ])
        #expect(Set(apps.map(\.title)) == ["Claude Code · 2", "Claude"])
    }

    @Test func aWebPageCountsForItsBrowser() {
        let web =
            "/System/Library/Frameworks/WebKit.framework/Versions/A/XPCServices/com.apple.WebKit.WebContent.xpc/Contents/MacOS/com.apple.WebKit.WebContent"
        let safari = "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app"
        let apps = group([
            sample(2, web, responsible: "\(safari)/Contents/MacOS/Safari"), sample(3, "\(safari)/Contents/MacOS/Safari"), sample(4, web),
        ])
        #expect(apps.first { $0.name == "Safari" }?.processes.count == 2)
        #expect(apps.first { $0.name == "Safari" }?.protection == MemoryApp.Protection.none)
        #expect(apps.first { $0.name != "Safari" }?.protection == .all)
    }

    // MARK: What may be touched

    @Test(arguments: [
        "/System/Library/CoreServices/Finder.app/Contents/MacOS/Finder", "/System/Library/CoreServices/Dock.app/Contents/MacOS/Dock",
        "/usr/libexec/secd", "/usr/sbin/cfprefsd", "/sbin/launchd",
        "/Library/Apple/System/Library/CoreServices/XProtect.app/Contents/MacOS/XProtect",
        "/Users/ana/www/token-island/DrIsland.app/Contents/MacOS/DrIsland", "",
    ])
    func theSystemAndTheIslandAreProtected(path: String) {
        #expect(group([sample(2, path)]).allSatisfy { $0.protection == .all && $0.actions.isEmpty })
    }

    @Test func whatTheIslandStartedIsPartOfIt() {
        let apps = group([
            sample(999, "/x/DrIsland.app/Contents/MacOS/DrIsland"), sample(5, "/usr/bin/perl", parent: 999), sample(6, "/usr/bin/perl"),
        ])
        #expect(apps.first { $0.processes.contains { $0.pid == 5 } }?.protection == .all)
        #expect(apps.first { $0.processes.contains { $0.pid == 6 } }?.protection == MemoryApp.Protection.none)
    }

    @Test(arguments: [
        "/Applications/Slack.app/Contents/MacOS/Slack", "/System/Applications/Mail.app/Contents/MacOS/Mail", "/Users/ana/bin/vite",
    ])
    func whatTheUserOpenedIsNot(path: String) {
        #expect(group([sample(2, path)]).first?.actions == [.pause, .close])
    }

    /// Pausing what sits between the mouse and the Mac could freeze the pointer.
    @Test func anAppThatInterceptsInputCannotBePaused() throws {
        let app = try #require(group([sample(2, "/Applications/Logi.app/Contents/MacOS/Logi", taps: true)]).first)
        #expect(app.protection == .pause)
        #expect(app.actions == [.close])
    }

    // MARK: Paused

    @Test func aPausedAppOffersToResume() throws {
        let app = try #require(group([sample(2, "/a/node", stopped: true), sample(3, "/a/node", stopped: true)]).first)
        #expect(app.pausedCount == 2)
        #expect(app.pausedText == "pausado")
        #expect(app.actions == [.resume, .close])
        #expect(app.tone == .paused)
    }

    /// One more process of the same name started later: what is paused can still be resumed.
    @Test func partOfAnAppPausedSaysSo() throws {
        let app = try #require(group([sample(2, "/a/node", stopped: true), sample(3, "/a/node")]).first)
        #expect(app.pausedText == "1 de 2")
        #expect(app.actions == [.resume, .close])
    }

    // MARK: CPU

    @Test func cpuIsTheShareOfOneCoreSinceTheLastReading() throws {
        let before = [sample(2, "/a/node", cpu: 1_000_000_000), sample(3, "/a/node", cpu: 0)]
        let now = [
            sample(2, "/a/node", cpu: 3_000_000_000), sample(3, "/a/node", cpu: 1_000_000_000), sample(4, "/a/node", cpu: 9_000_000_000),
        ]
        // 2 s + 1 s of CPU in 2 s; the process that was not there before has nothing to compare with.
        #expect(try #require(group(now, since: before, seconds: 2).first?.cpu) == 150)
        #expect(group(now).first?.cpu == nil)
    }

    /// The same number given to another process: its time has nothing to do with the old one's.
    @Test func aReusedNumberIsAnotherProcess() {
        let before = ProcessSample(
            identity: ProcessIdentity(pid: 2, startedAt: 1), parent: 1, path: "/a/node", footprint: 1, cpuTime: 5_000_000_000)
        let now = ProcessSample(identity: ProcessIdentity(pid: 2, startedAt: 9), parent: 1, path: "/a/node", footprint: 1, cpuTime: 1_000)
        #expect(group([now], since: [before], seconds: 1).first?.cpu == 0)
    }

    @Test func toneFollowsTheCPU() {
        func tone(_ percent: UInt64) -> MemoryApp.Tone? {
            group([sample(2, "/a/x", cpu: percent * 10_000_000)], since: [sample(2, "/a/x")], seconds: 1).first?.tone
        }
        #expect(tone(49) == .calm)
        #expect(tone(50) == .busy)
        #expect(tone(99) == .busy)
        #expect(tone(100) == .heavy)
        #expect(group([sample(2, "/a/x")]).first?.tone == .calm)
    }

    // MARK: Asking first

    @Test func closingAlwaysAsksAndPausingOnlyWithContainersInside() throws {
        let chrome = try #require(group([sample(2, "\(Self.chrome)/Contents/MacOS/Google Chrome")]).first)
        #expect(chrome.question(for: .close) == "Fechar?")
        #expect(chrome.question(for: .pause) == nil)
        #expect(chrome.question(for: .resume) == nil)
        let node = try #require(group([sample(2, "/a/node"), sample(3, "/a/node")]).first)
        #expect(node.question(for: .close) == "Fechar 2?")
        let orbStack = try #require(group([sample(2, "/Applications/OrbStack.app/Contents/MacOS/OrbStack")]).first)
        #expect(orbStack.question(for: .pause) == "Pausar containers?")
        #expect(orbStack.question(for: .close) == "Fechar containers?")
    }
}
