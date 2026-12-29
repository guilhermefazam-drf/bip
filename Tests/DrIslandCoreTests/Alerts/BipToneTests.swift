import DrIslandCore
import Foundation
import Testing

@Suite struct BipToneTests {
    private let wav = BipTone.wav()

    private var samples: [Int16] {
        stride(from: 44, to: wav.count - 1, by: 2).map { Int16(bitPattern: UInt16(wav[$0]) | UInt16(wav[$0 + 1]) << 8) }
    }

    @Test func isAWaveFileWithAMatchingSize() {
        #expect(String(decoding: wav[0..<4], as: UTF8.self) == "RIFF")
        #expect(String(decoding: wav[8..<12], as: UTF8.self) == "WAVE")
        let dataSize = wav[40..<44].reversed().reduce(0) { $0 << 8 | Int($1) }
        #expect(dataSize == wav.count - 44)
        #expect(samples.count == Int(BipTone.duration * Double(BipTone.sampleRate)))
    }

    @Test func isTwoBeepsWithSilenceBetween() {
        let rate = Double(BipTone.sampleRate)
        func peak(from: Double, to: Double) -> Int { samples[Int(from * rate)..<Int(to * rate)].map { abs(Int($0)) }.max() ?? 0 }
        #expect(peak(from: 0, to: BipTone.beep) > 5_000)
        #expect(peak(from: BipTone.beep + 0.001, to: BipTone.beep + BipTone.gap - 0.001) == 0)
        #expect(peak(from: BipTone.beep + BipTone.gap, to: BipTone.duration - 0.001) > 5_000)
    }

    @Test func isAudibleButNotLoudAndDoesNotClick() {
        let peak = samples.map { abs(Int($0)) }.max() ?? 0
        #expect(peak > 5_000 && peak < 16_000)
        #expect(abs(Int(samples.first ?? 1)) < 100)
        #expect(abs(Int(samples.last ?? 1_000)) < 100)
    }
}
