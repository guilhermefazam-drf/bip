import SwiftUI

/// BIP's mark: a speech bubble, after the Doutor Finanças one. In a 100×100 box, the same as `scripts/tools/make-icon.swift`.
struct BubbleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let unit = rect.width / 100
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * unit, y: rect.minY + y * unit) }
        var path = Path(
            roundedRect: CGRect(x: rect.minX + 2 * unit, y: rect.minY + 4 * unit, width: 96 * unit, height: 78 * unit),
            cornerRadius: 20 * unit, style: .continuous)
        path.move(to: point(63, 81))
        path.addLine(to: point(50, 96))
        path.addLine(to: point(37, 81))
        path.closeSubpath()
        return path
    }
}
