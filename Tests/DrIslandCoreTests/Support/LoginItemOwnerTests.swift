import Testing

@testable import DrIslandCore

@Suite struct LoginItemOwnerTests {
    @Test(arguments: ["/Applications/DrIsland.app", "/Users/ana/Applications/DrIsland.app", "/Users/ana/www/token-island/DrIsland.app"])
    func anInstalledAppOwnsTheLoginItem(path: String) {
        #expect(LoginItemOwner.canOwn(path: path, isTestCopy: false))
    }

    /// Every copy has the same identifier, and macOS opens the last one that asked about the login item.
    @Test func aTestCopyNeverDoes() {
        #expect(!LoginItemOwner.canOwn(path: "/Users/ana/www/token-island/.build/DrIsland-dev.app", isTestCopy: true))
        #expect(!LoginItemOwner.canOwn(path: "/Applications/DrIsland.app", isTestCopy: true))
    }

    /// Gone by the next login: cleaned folders and the copy macOS makes of a quarantined app.
    @Test(arguments: [
        "/private/tmp/check/DrIsland.app", "/tmp/DrIsland.app",
        "/private/var/folders/xy/T/AppTranslocation/1234/d/DrIsland.app", "/var/folders/xy/T/DrIsland.app",
    ])
    func aPlaceThatDoesNotLastDoesNot(path: String) {
        #expect(!LoginItemOwner.canOwn(path: path, isTestCopy: false))
    }

    @Test func theDiskImageDoesNotButAnExternalDiskDoes() {
        #expect(!LoginItemOwner.canOwn(path: "/Volumes/Dr Island/DrIsland.app", isTestCopy: false, isReadOnlyVolume: true))
        #expect(LoginItemOwner.canOwn(path: "/Volumes/Disco/DrIsland.app", isTestCopy: false, isReadOnlyVolume: false))
    }

    @Test func aFolderThatOnlyStartsAlikeCounts() {
        #expect(LoginItemOwner.canOwn(path: "/tmpfiles/DrIsland.app", isTestCopy: false))
    }
}
