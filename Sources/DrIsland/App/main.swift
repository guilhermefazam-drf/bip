import AppKit
import DrIslandCore

let app = NSApplication.shared
// Before the delegate exists: its stores save preferences as they are created, which would make a new installation
// look like one that was already in use.
let delegate = MainActor.assumeIsolated {
    Settings.migrateLegacyDefaults()
    return AppDelegate(launchPlan: DemoData.isOn ? .nothing : Settings.prepareOnboarding())
}
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
