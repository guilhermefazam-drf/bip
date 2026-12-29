import Foundation

/// The launch «bip»: a double beep like a hospital monitor's, generated here (16-bit mono WAV), so the app ships no
/// sound file.
public enum BipTone {
    public static let sampleRate = 44_100
    /// Each of the two beeps, and the silence between them.
    public static let beep = 0.11
    public static let gap = 0.09
    public static let duration = beep * 2 + gap
    private static let frequency = 1_100.0
    private static let volume = 0.35
    /// The fade in and out that keeps the speaker from clicking.
    private static let fade = 0.008

    public static func wav() -> Data {
        let count = Int(duration * Double(sampleRate))
        var data = Data("RIFF".utf8)
        func append<T: FixedWidthInteger>(_ value: T) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
        append(UInt32(36 + count * 2))
        data.append(contentsOf: Array("WAVEfmt ".utf8))
        append(UInt32(16))  // format chunk size
        append(UInt16(1))  // PCM
        append(UInt16(1))  // mono
        append(UInt32(sampleRate))
        append(UInt32(sampleRate * 2))  // bytes per second
        append(UInt16(2))  // bytes per sample
        append(UInt16(16))  // bits per sample
        data.append(contentsOf: Array("data".utf8))
        append(UInt32(count * 2))
        for index in 0..<count {
            let time = Double(index) / Double(sampleRate)
            // The time within the current beep; in the gap the envelope is zero.
            let local = time < beep ? time : time - beep - gap
            let envelope = max(0, min(1, local / fade, (beep - local) / fade))
            append(Int16((sin(2 * .pi * frequency * time) * envelope * volume * Double(Int16.max)).rounded()))
        }
        return data
    }
}
