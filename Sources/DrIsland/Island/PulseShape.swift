import SwiftUI

/// BIP's mark: the line of a heartbeat, one "bip". The same points `scripts/tools/make-icon.swift` draws.
struct PulseShape: Shape {
    /// In a 90×90 box, top-left origin.
    private static let points: [(x: CGFloat, y: CGFloat)] = [(11, 48), (29, 48), (37, 26), (49, 70), (58, 38), (64, 48), (79, 48)]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addLines(Self.points.map { CGPoint(x: rect.minX + $0.x / 90 * rect.width, y: rect.minY + $0.y / 90 * rect.height) })
        return path
    }
}
