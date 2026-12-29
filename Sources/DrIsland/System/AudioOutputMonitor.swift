import CoreAudio
import Foundation

/// Says when an app starts or stops playing audio. Browsers and podcasts post no notification of their own, so without
/// this the closed island only notices them at the next reading. It listens to each process and not to the output
/// device: a call app (Teams) keeps the device running all day, and then the device never changes state. It only
/// listens: no audio is read, and it needs no permission. Before macOS 14.2 there is no process list, so it says nothing.
@MainActor
final class AudioOutputMonitor {
    private let onChange: () -> Void
    private var listeners: [AudioObjectID: AudioObjectPropertyListenerBlock] = [:]
    private var playing: Set<AudioObjectID> = []

    init(onChange: @escaping () -> Void) {
        self.onChange = onChange
        var list = Self.address(kAudioHardwarePropertyProcessObjectList)
        AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject), &list, .main) { [weak self] _, _ in
            MainActor.assumeIsolated { self?.follow() }
        }
        follow()
    }

    /// Listens to the processes that arrived and forgets the ones that left.
    private func follow() {
        let processes = Set(Self.processes())
        // macOS announces changes of `IsRunning` only, never of `IsRunningOutput`, which is read when it does.
        var running = Self.address(kAudioProcessPropertyIsRunning)
        for (process, listener) in listeners where !processes.contains(process) {
            AudioObjectRemovePropertyListenerBlock(process, &running, .main, listener)
            listeners[process] = nil
        }
        for process in processes where listeners[process] == nil {
            let listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in MainActor.assumeIsolated { self?.check() } }
            AudioObjectAddPropertyListenerBlock(process, &running, .main, listener)
            listeners[process] = listener
        }
        check()
    }

    /// Tells only when the set of processes playing changed: processes come and go without making a sound.
    private func check() {
        let now = Set(listeners.keys.filter(Self.isPlaying))
        guard now != playing else { return }
        playing = now
        onChange()
    }

    private static func processes() -> [AudioObjectID] {
        let system = AudioObjectID(kAudioObjectSystemObject)
        var list = address(kAudioHardwarePropertyProcessObjectList)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(system, &list, 0, nil, &size) == noErr else { return [] }
        var processes = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(system, &list, 0, nil, &size, &processes) == noErr else { return [] }
        return Array(processes.prefix(Int(size) / MemoryLayout<AudioObjectID>.size))
    }

    private static func isPlaying(_ process: AudioObjectID) -> Bool {
        var output = address(kAudioProcessPropertyIsRunningOutput)
        var running: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        return AudioObjectGetPropertyData(process, &output, 0, nil, &size, &running) == noErr && running != 0
    }

    private static func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
    }
}
