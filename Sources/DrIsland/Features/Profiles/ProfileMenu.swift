import DrIslandCore
import SwiftUI

/// The list of profiles, drawn inside the island: a system menu would need the panel to take the focus.
struct ProfileMenu: View {
    let profiles: [Profile]
    let activeID: UUID
    let choose: (UUID) -> Void

    @Environment(\.islandPalette) private var palette

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 10, style: .continuous)
        VStack(alignment: .leading, spacing: 2) {
            ForEach(profiles) { profile in
                Button {
                    choose(profile.id)
                } label: {
                    HStack(spacing: 8) {
                        Text(profile.name).font(.system(size: 12, weight: .medium)).lineLimit(1)
                        Spacer(minLength: 0)
                        if profile.id == activeID {
                            Image(systemName: "checkmark").font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Color(palette.accent))
                        }
                    }
                    .padding(.horizontal, 8)
                    .frame(height: 26)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.islandPress)
                .accessibilityAddTraits(profile.id == activeID ? .isSelected : [])
            }
        }
        .padding(4)
        .frame(width: 180)
        .foregroundStyle(Color(palette.text))
        // Opaque under the translucent surface: the cards behind must not show through.
        .background(shape.fill(Color(palette.surface)).background(shape.fill(palette.isLight ? Color.white : Color.black)))
        .overlay(shape.strokeBorder(Color(palette.border), lineWidth: 1))
        .shadow(color: .black.opacity(0.4), radius: 12, y: 4)
    }
}
