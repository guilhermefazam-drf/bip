import AppKit
import SwiftUI

/// The aurora under the closed notch while music plays: soft patches of the border's colours that hang below it, each
/// drifting and swelling at its own pace (made up: it does not follow the sound). It goes behind the island. Core
/// Animation moves it, not SwiftUI, so the app does no work per frame.
struct AuroraGlow: NSViewRepresentable {
    /// How far the light hangs below the notch, and how far past its sides: little, the menus are there.
    static let reach: CGFloat = 26
    static let spread: CGFloat = 14

    let colors: [Color]
    let moves: Bool

    func makeNSView(context: Context) -> AuroraGlowView { AuroraGlowView() }

    func updateNSView(_ view: AuroraGlowView, context: Context) {
        view.update(colors: colors.map { NSColor($0) }, moves: moves)
    }
}

final class AuroraGlowView: NSView {
    /// Each patch: where it rests (0…1 along the notch), how far it drifts, and the seconds each drift and swell take.
    private static let patches: [(place: CGFloat, drift: CGFloat, driftTime: CFTimeInterval, swellTime: CFTimeInterval)] = [
        (0.14, 0.18, 5.2, 2.6), (0.38, -0.22, 6.8, 3.4), (0.62, 0.2, 4.4, 2.2), (0.86, -0.16, 7.6, 3.0),
    ]
    private static let driftKey = "drift", swellKey = "swell"

    private let layers = AuroraGlowView.patches.map { _ in CAGradientLayer() }
    private var moves = false

    override var isFlipped: Bool { true }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        for patch in layers {
            patch.type = .radial
            patch.startPoint = CGPoint(x: 0.5, y: 0.5)
            patch.endPoint = CGPoint(x: 1, y: 1)
            layer?.addSublayer(patch)
        }
    }

    @available(*, unavailable) required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    func update(colors: [NSColor], moves: Bool) {
        self.moves = moves
        for (index, patch) in layers.enumerated() where !colors.isEmpty {
            let color = colors[index % colors.count]
            patch.colors = [0.9, 0.45, 0].map { color.withAlphaComponent($0).cgColor }
        }
        animate()
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let notch = bounds.width - 2 * AuroraGlow.spread
        for (layer, patch) in zip(layers, Self.patches) {
            layer.bounds = CGRect(x: 0, y: 0, width: notch * 0.5, height: 2 * AuroraGlow.reach)
            layer.position = CGPoint(x: AuroraGlow.spread + notch * patch.place, y: bounds.height - AuroraGlow.reach)
            layer.removeAllAnimations()  // the drift is measured from the width
        }
        CATransaction.commit()
        animate()
    }

    // Leaving a window drops the animations, so they start again on arriving in one.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        animate()
    }

    private func animate() {
        let notch = bounds.width - 2 * AuroraGlow.spread
        for (layer, patch) in zip(layers, Self.patches) {
            guard moves, window != nil, notch > 0 else {
                layer.removeAllAnimations()
                continue
            }
            if layer.animation(forKey: Self.driftKey) == nil {
                let drift = CABasicAnimation(keyPath: "position.x")
                drift.byValue = notch * patch.drift
                add(drift, to: layer, duration: patch.driftTime, key: Self.driftKey)
            }
            if layer.animation(forKey: Self.swellKey) == nil {
                let swell = CABasicAnimation(keyPath: "transform.scale.y")
                swell.fromValue = 0.6
                swell.toValue = 1.15
                add(swell, to: layer, duration: patch.swellTime, key: Self.swellKey)
            }
        }
    }

    private func add(_ animation: CABasicAnimation, to layer: CALayer, duration: CFTimeInterval, key: String) {
        animation.duration = duration
        animation.autoreverses = true
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        animation.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 30)
        layer.add(animation, forKey: key)
    }
}
