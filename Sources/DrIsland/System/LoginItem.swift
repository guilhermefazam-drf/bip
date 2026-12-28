import DrIslandCore
import Foundation
import ServiceManagement

/// «Abrir ao iniciar sessão no Mac». The only place that talks to `SMAppService`: see `LoginItemOwner` for why some
/// copies must not even ask.
enum LoginItem {
    static let isAvailable: Bool = {
        let bundle = Bundle.main
        let volume = try? bundle.bundleURL.resourceValues(forKeys: [.volumeIsReadOnlyKey])
        return LoginItemOwner.canOwn(
            path: bundle.bundlePath, isTestCopy: bundle.object(forInfoDictionaryKey: "DRTestCopy") as? Bool ?? false,
            isReadOnlyVolume: volume?.volumeIsReadOnly ?? false)
    }()

    static var isEnabled: Bool { isAvailable && SMAppService.mainApp.status == .enabled }

    static func setEnabled(_ enabled: Bool) throws {
        guard isAvailable else { return }
        let status = SMAppService.mainApp.status
        if enabled ? status == .enabled : (status == .notRegistered || status == .notFound) { return }
        if enabled { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
    }

    /// At launch, asks for the state so macOS points an enabled login item back at this copy, in case another one took it.
    /// It never turns the item on.
    static func reclaim() {
        guard isAvailable else { return }
        Task.detached(priority: .utility) { _ = isEnabled }
    }
}
