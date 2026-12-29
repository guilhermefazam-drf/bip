import DrIslandCore
import SwiftUI

/// The launch splash: BIP's mark draws its pulse and beats once, with «by» and the animated Doutor Finanças logo under
/// it. It leaves with the logo, just before the mini island closes. With Reduce Motion it only fades in.
struct SplashBrand: View {
    let logo: NSImage
    let ink: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drawn: CGFloat = 0
    @State private var beat: CGFloat = 1
    @State private var shown = false

    private static let markSize: CGFloat = 30
    private static let logoHeight: CGFloat = 16

    var body: some View {
        VStack(spacing: 5) {
            HStack(spacing: 8) {
                mark
                Text("BIP").font(.system(size: 20, weight: .bold)).foregroundStyle(ink)
            }
            HStack(spacing: 5) {
                Text("by").font(.system(size: 10)).foregroundStyle(ink.opacity(0.55))
                SplashLogo(image: logo)
                    .frame(width: Self.logoHeight * 240 / 42, height: Self.logoHeight)
            }
        }
        .opacity(shown ? 1 : 0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("BIP by Doutor Finanças")
        .task { await play() }
    }

    private var mark: some View {
        RoundedRectangle(cornerRadius: Self.markSize * 0.24, style: .continuous)
            .fill(Color(ThemeColor.brandBlue))
            .overlay {
                PulseShape()
                    .trim(from: 0, to: reduceMotion ? 1 : drawn)
                    .stroke(.white, style: StrokeStyle(lineWidth: Self.markSize / 15, lineCap: .round, lineJoin: .round))
            }
            .frame(width: Self.markSize, height: Self.markSize)
            .scaleEffect(beat)
    }

    private func play() async {
        // The mini island is still growing out of the notch.
        try? await Task.sleep(for: .milliseconds(200))
        withAnimation(.easeOut(duration: 0.25)) { shown = true }
        guard !reduceMotion else { return }
        withAnimation(.easeInOut(duration: 0.55)) { drawn = 1 }
        try? await Task.sleep(for: .milliseconds(550))
        withAnimation(.spring(response: 0.2, dampingFraction: 0.45)) { beat = 1.14 }
        try? await Task.sleep(for: .milliseconds(150))
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { beat = 1 }
        // Out with the logo, which folds back about 3 s after the mini island opened.
        try? await Task.sleep(for: .milliseconds(2100))
        withAnimation(.easeIn(duration: 0.22)) { shown = false }
    }
}
