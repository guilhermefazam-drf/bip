import Testing

@testable import DrIslandCore

@Suite struct AppVersionTests {
    @Test func comparesNumberByNumber() throws {
        #expect(try #require(AppVersion("1.9.0")) < #require(AppVersion("1.10.0")))
        #expect(try #require(AppVersion("2.0")) > #require(AppVersion("1.99.99")))
        #expect(try #require(AppVersion("1.4")) < #require(AppVersion("1.4.1")))
    }

    @Test func trailingZerosAndThePrefixDoNotCount() throws {
        #expect(AppVersion("v1.4.0") == AppVersion("1.4"))
        #expect(try #require(AppVersion("v1.10.0")).parts == [1, 10])
        #expect(try #require(AppVersion("0.0")).parts == [0])
    }

    @Test(arguments: ["", "v", "1.", ".1", "1..2", "1.4-beta", "a.b", "1.4 ", "vv1", "1.2.3.4.5", "1234567", "١", "../1"])
    func anythingElseIsRefused(_ text: String) { #expect(AppVersion(text) == nil) }
}
