import DrIslandCore
import SwiftUI

/// The launch splash, with the movement of the Doutor Finanças preloader led by BIP's mark: it pops in at the centre,
/// slides to the left while «BIP» slides out from behind it (the Doutor Finanças signature fades into the corner),
/// holds, and folds back. Then,
/// alone again, it draws its pulse and beats (the «bip») and shrinks away just before the mini island closes. With Reduce
/// Motion it only fades in.
struct SplashBrand: View {
    let logo: NSImage
    let ink: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var markScale: CGFloat = 0
    @State private var drawn: CGFloat = 0
    /// 0: the mark alone at the centre, the word behind it; 1: everything in place.
    @State private var slide: CGFloat = 0
    @State private var motionBlur: CGFloat = 0
    @State private var faded = false
    @State private var wordsWidth: CGFloat = 0

    private static let markSize: CGFloat = 44
    private static let logoHeight: CGFloat = 11
    private static let gap: CGFloat = 6

    var body: some View {
        lockup
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .bottomTrailing) { signature }
            .opacity(reduceMotion && !faded ? 0 : 1)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("BIP by Doutor Finanças")
            .task { await play() }
    }

    private var lockup: some View {
        HStack(spacing: Self.gap) {
            // Above the word, which comes out from behind it.
            mark.zIndex(1)
            word
                .background(GeometryReader { geo in Color.clear.onAppear { wordsWidth = geo.size.width } })
                .offset(x: -(wordsWidth + Self.gap) * (1 - slide))
                // Only to the right of the mark's edge, wherever the mark is.
                .mask { Rectangle().padding(.leading, -Self.gap) }
        }
        .fixedSize()
        // Keeps the mark at the centre while it is alone.
        .offset(x: (wordsWidth + Self.gap) / 2 * (1 - slide))
        .blur(radius: motionBlur)
    }

    private var word: some View {
        Text("BIP").font(.system(size: 30, weight: .bold)).foregroundStyle(ink).fixedSize()
    }

    /// «by» Doutor Finanças, small and grey in the corner: it only fades in and out with the word.
    private var signature: some View {
        HStack(spacing: 4) {
            Text("by").font(.system(size: 9))
            Image(nsImage: logo).renderingMode(.template).resizable().interpolation(.high).aspectRatio(contentMode: .fit)
                .frame(height: Self.logoHeight)
        }
        .foregroundStyle(ink.opacity(0.45))
        .opacity(slide)
    }

    private var mark: some View {
        BubbleShape()
            .fill(Color(ThemeColor.brandBlue))
            .overlay {
                // The heartbeat, centred on the bubble's body (above the tail).
                PulseShape()
                    .trim(from: 0, to: reduceMotion ? 1 : drawn)
                    .stroke(.white, style: StrokeStyle(lineWidth: Self.markSize / 13, lineCap: .round, lineJoin: .round))
                    .offset(y: -Self.markSize * 0.1)
            }
            .frame(width: Self.markSize, height: Self.markSize)
            .scaleEffect(reduceMotion ? 1 : markScale)
    }

    private func play() async {
        // The mini island is still growing out of the notch: the mark arrives a beat later.
        try? await Task.sleep(for: .milliseconds(240))
        if reduceMotion {
            slide = 1
            withAnimation(.easeOut(duration: 0.3)) { faded = true }
            LaunchBip.play()
            return
        }
        drawn = 1
        withAnimation(.spring(response: 0.42, dampingFraction: 0.55)) { markScale = 1 }
        try? await Task.sleep(for: .milliseconds(350))
        await move(to: 1, duration: 0.6)
        // Show everything, then fold it back behind the mark.
        try? await Task.sleep(for: .milliseconds(850))
        await move(to: 0, duration: 0.45)
        // The «bip» last, with the mark alone: its line draws again and it beats, then it goes.
        drawn = 0
        try? await Task.sleep(for: .milliseconds(30))
        withAnimation(.easeInOut(duration: 0.3)) { drawn = 1 }
        try? await Task.sleep(for: .milliseconds(230))
        withAnimation(.spring(response: 0.18, dampingFraction: 0.45)) { markScale = 1.22 }
        LaunchBip.play()
        try? await Task.sleep(for: .milliseconds(150))
        // Gone just before the mini island closes (3.5 s after it opened).
        withAnimation(.easeIn(duration: 0.2)) { markScale = 0 }
    }

    /// Slides the mark and the word, with a short motion blur while they move.
    private func move(to target: CGFloat, duration: Double) async {
        withAnimation(.timingCurve(0.65, 0, 0.35, 1, duration: duration)) { slide = target }
        withAnimation(.easeIn(duration: duration * 0.4)) { motionBlur = 1.6 }
        try? await Task.sleep(for: .milliseconds(Int(duration * 400)))
        withAnimation(.easeOut(duration: duration * 0.6)) { motionBlur = 0 }
        try? await Task.sleep(for: .milliseconds(Int(duration * 600)))
    }
}
