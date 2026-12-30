import DrIslandCore
import SwiftUI

/// The active profile, on the island's header; a click opens `ProfileMenu`.
struct ProfileButton: View {
    let name: String
    /// Only the initial, where the header has no room for the name.
    let compact: Bool
    let isOpen: Bool
    let ink: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 3) {
                Text(compact ? String(name.prefix(1)).uppercased() : name)
                    .font(.system(size: 11, weight: .semibold)).lineLimit(1).truncationMode(.tail)
                    .frame(maxWidth: 90).fixedSize()
                Image(systemName: "chevron.down").font(.system(size: 8, weight: .semibold))
            }
            .foregroundStyle(ink.opacity(0.75))
            .padding(.horizontal, 7)
            .frame(minWidth: 24, minHeight: 24, maxHeight: 24)
            .background(RoundedRectangle(cornerRadius: 7).fill(ink.opacity(isOpen ? 0.16 : 0.08)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.islandPress)
        .help("Perfil: \(name)")
        .accessibilityLabel("Perfil: \(name)")
        .accessibilityHint("Escolher outro perfil")
    }
}
