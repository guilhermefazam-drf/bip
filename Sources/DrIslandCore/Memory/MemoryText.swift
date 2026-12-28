import Foundation

/// The numbers of the memory card.
public enum MemoryText {
    public static func size(_ bytes: UInt64) -> String {
        let megabytes = Double(bytes) / 1_048_576
        if megabytes < 1024 { return "\(Int(megabytes)) MB" }
        return String(format: "%.1f", megabytes / 1024).replacingOccurrences(of: ".", with: ",") + " GB"
    }

    /// Empty until there is a second reading to compare with.
    public static func cpu(_ percent: Double?) -> String { percent.map { "\(Int($0.rounded())) %" } ?? "" }
}
