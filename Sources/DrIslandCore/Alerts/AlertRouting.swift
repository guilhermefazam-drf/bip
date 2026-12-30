import Foundation

/// Splits the changes of a reading between those the active profile announces and those only written down because
/// another profile wants them.
public enum AlertRouting {
    public static func split(
        _ changes: [PRChange], active: (PRChange.Kind) -> Bool, others: [(PRChange.Kind) -> Bool]
    ) -> (announce: [PRChange], record: [PRChange]) {
        let announce = changes.filter { active($0.kind) }
        let record = changes.filter { change in active(change.kind) || others.contains { $0(change.kind) } }
        return (announce, record)
    }
}
