import Foundation

/// The numbers behind the flow chart.
public struct FlowResult: Equatable, Sendable {
    public var rows: [FlowStatusRow]
    public var stuck: [FlowStuckTask]
    /// Open tasks in the sprint that are flagged.
    public var flaggedOpen: Int
    /// Every unflagged open task stuck long enough, including the ones `stuck` leaves out.
    public var stuckUnflagged: Int

    public init(rows: [FlowStatusRow], stuck: [FlowStuckTask], flaggedOpen: Int, stuckUnflagged: Int = 0) {
        self.rows = rows; self.stuck = stuck; self.flaggedOpen = flaggedOpen; self.stuckUnflagged = stuckUnflagged
    }
}
