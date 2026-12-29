import AVFoundation
import DrIslandCore

/// Plays the launch «bip» once per run, however many screens show the splash. Silent when switched off in the settings
/// or during quiet hours.
@MainActor enum LaunchBip {
    private static var played = false
    /// Kept while it sounds.
    private static var player: AVAudioPlayer?

    static func play() {
        guard !played else { return }
        played = true
        guard UserDefaults.standard.bool(forKey: SettingsKey.launchBip), !Settings.isQuiet else { return }
        player = try? AVAudioPlayer(data: BipTone.wav())
        player?.play()
    }
}
