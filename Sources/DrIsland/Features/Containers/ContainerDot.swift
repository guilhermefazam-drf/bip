import DrIslandCore
import SwiftUI

/// The state of a container or project.
struct ContainerDot: View {
    let tone: ContainerTone
    @Environment(\.islandPalette) private var palette

    var body: some View { StateDot(color: color) }

    private var color: Color? {
        switch tone {
        case .stopped: nil
        case .running: Color(palette.green)
        case .attention: Color(palette.amber)
        case .failing: Color(palette.red)
        }
    }
}
