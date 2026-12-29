import Testing

@testable import DrIslandCore

@Suite struct MemoryTextTests {
    @Test func sizes() {
        #expect(MemoryText.size(4106 << 20) == "4,0 GB")
        #expect(MemoryText.size(763 << 20) == "763 MB")
        #expect(MemoryText.size(1023 << 20) == "1023 MB")
        #expect(MemoryText.size(1024 << 20) == "1,0 GB")
        #expect(MemoryText.size(12 << 30) == "12,0 GB")
        #expect(MemoryText.size(1000) == "0 MB")
    }

    @Test func cpu() {
        #expect(MemoryText.cpu(277.4) == "CPU 277 %")
        #expect(MemoryText.cpu(0.2) == "CPU 0 %")
        #expect(MemoryText.cpu(nil) == "")
    }

    /// Past 100 % is right: the scale is one core, and the Mac has several.
    @Test func cpuInCores() {
        #expect(MemoryText.cores(277.4, of: 10) == "CPU 277 % de um núcleo: 2,8 dos 10 do Mac")
        #expect(MemoryText.cores(100, of: 8) == "CPU 100 % de um núcleo: 1,0 dos 8 do Mac")
        #expect(MemoryText.cores(nil, of: 10) == nil)
    }

    @Test func pressure() {
        #expect(MemoryPressure(level: 1, free: 73).text == "normal · 73 % livre")
        #expect(MemoryPressure(level: 2, free: 20).text == "alta · 20 % livre")
        #expect(MemoryPressure(level: 4, free: 5).text == "crítica · 5 % livre")
        #expect(MemoryPressure(level: 9, free: 50).state == .normal)
    }
}
