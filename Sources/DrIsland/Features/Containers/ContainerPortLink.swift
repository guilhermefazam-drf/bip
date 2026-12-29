import AppKit
import DrIslandCore
import SwiftUI

/// A published port, «:8080»: a click opens it in the browser.
struct ContainerPortLink: View {
    let port: Int
    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    var body: some View {
        Button {
            if let url = URL(string: "http://localhost:\(port)") { NSWorkspace.shared.open(url) }
        } label: {
            Text(verbatim: ":\(port)")
                .font(.system(size: CGFloat(metrics.metaSize)).monospacedDigit())
                .foregroundStyle(Color(palette.info))
                .fixedSize()
                .contentShape(Rectangle())
        }
        .buttonStyle(.islandPress)
        .pointingHandCursor()
        .islandTip("Abrir localhost:\(port) no browser")
    }
}
