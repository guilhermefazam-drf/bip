import Foundation

/// The numbers of the memory card.
public enum MemoryText {
    public static func size(_ bytes: UInt64) -> String {
        let megabytes = Double(bytes) / 1_048_576
        if megabytes < 1024 { return "\(Int(megabytes)) MB" }
        return decimal(megabytes / 1024) + " GB"
    }

    /// Empty until there is a second reading to compare with.
    public static func cpu(_ percent: Double?) -> String { percent.map { "CPU \(Int($0.rounded())) %" } ?? "" }

    /// What the percentage means, in cores; nil until there is a second reading.
    public static func cores(_ percent: Double?, of total: Int) -> String? {
        percent.map { "\(cpu($0)) de um núcleo: \(decimal($0 / 100)) dos \(total) do Mac" }
    }

    private static func decimal(_ value: Double) -> String { String(format: "%.1f", value).replacingOccurrences(of: ".", with: ",") }
}
