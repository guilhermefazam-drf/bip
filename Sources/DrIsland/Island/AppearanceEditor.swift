import DrIslandCore
import SwiftUI

/// The panel above the tiles in the «Editar» mode: the number of columns and «Aparência» › «Tema e tamanho», so the
/// island is changed while it is looked at. It only shows values and reports choices; `IslandView` saves them.
struct AppearanceEditor: View {
    let columns: Int
    let theme: IslandTheme
    let style: IslandStyle
    let density: IslandDensity
    let textPercent: Double
    let glass: Bool
    /// The cards are no longer as they were when «Editar» was entered.
    let canRestore: Bool
    let width: CGFloat
    let setColumns: (Int) -> Void
    let setTheme: (IslandTheme) -> Void
    let setStyle: (IslandStyle) -> Void
    let setDensity: (IslandDensity) -> Void
    let setTextPercent: (Double) -> Void
    let setGlass: (Bool) -> Void
    let arrange: () -> Void
    let restore: () -> Void
    let openSettings: () -> Void

    @Environment(\.islandPalette) private var palette
    @Environment(\.islandMetrics) private var metrics

    private var rowHeight: CGFloat { CGFloat(AppearancePanel.rowHeight(metrics)) }

    var body: some View {
        let radius = min(CGFloat(metrics.cardRadius), 10)
        VStack(spacing: CGFloat(AppearancePanel.rowGap)) {
            ForEach(AppearancePanel.rows(columns: columns), id: \.self) { row in
                HStack(spacing: CGFloat(metrics.columnGap)) {
                    ForEach(row, id: \.self) { control($0).frame(maxWidth: .infinity) }
                }
                .frame(height: rowHeight)
            }
        }
        .padding(.horizontal, CGFloat(metrics.cardSidePadding))
        .padding(.vertical, CGFloat(metrics.cardPadding))
        .frame(width: width)
        .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color(palette.surface)))
        .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color(palette.border), lineWidth: 0.5))
    }

    @ViewBuilder private func control(_ control: AppearancePanel.Control) -> some View {
        switch control {
        case .columns:
            labelled("Colunas") {
                ChipPicker(
                    group: "Colunas", options: (1...IslandLayoutConfig.maxColumns).map { (value: $0, title: "\($0)") },
                    selection: columns, select: setColumns)
            }
        case .theme:
            labelled("Tema") {
                ChipPicker(
                    group: "Tema", options: IslandTheme.allCases.map { (value: $0, title: $0.title) }, selection: theme,
                    select: setTheme)
            }
        case .style:
            labelled("Estilo") {
                ChipPicker(
                    group: "Estilo", options: IslandStyle.allCases.map { (value: $0, title: $0.title) }, selection: style,
                    select: setStyle)
            }
        case .density:
            labelled("Tamanho") {
                ChipPicker(
                    group: "Tamanho", options: IslandDensity.allCases.map { (value: $0, title: $0.title) }, selection: density,
                    select: setDensity)
            }
        case .textSize:
            labelled("Letra") { textStepper }
        case .glass:
            labelled(IslandGlass.isAvailable ? "Liquid Glass" : "Liquid Glass (macOS 26+)") { glassSwitch }
        case .arrange:
            button("Arrumar", help: "Põe os cards na disposição recomendada, sem ligar nem desligar nenhum", action: arrange)
        case .restore:
            button("Repor", help: "Volta à disposição dos cards que tinhas ao entrar em «Editar»", action: restore)
                .disabled(!canRestore)
                .opacity(canRestore ? 1 : 0.4)
        case .settings:
            button("Definições…", help: "Abre Definições → Aparência", action: openSettings)
        }
    }

    private func labelled<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 8) {
            Text(title).font(.system(size: CGFloat(metrics.bodySize))).foregroundStyle(Color(palette.textSecondary))
                .lineLimit(1).minimumScaleFactor(0.7)
                .accessibilityHidden(true)  // each control names its group
            Spacer(minLength: 4)
            content()
        }
    }

    private var textStepper: some View {
        HStack(spacing: 4) {
            step("minus", by: -1, enabled: textPercent > IslandTextScale.range.lowerBound)
            Text("\(Int(textPercent)) %").font(.system(size: CGFloat(metrics.metaSize))).monospacedDigit().lineLimit(1)
                .fixedSize()
            step("plus", by: 1, enabled: textPercent < IslandTextScale.range.upperBound)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Tamanho da letra")
        .accessibilityValue("\(Int(textPercent)) %")
        .accessibilityAdjustableAction { direction in
            setTextPercent(IslandTextScale.stepped(textPercent, by: direction == .increment ? 1 : -1))
        }
    }

    private func step(_ icon: String, by steps: Int, enabled: Bool) -> some View {
        Button {
            setTextPercent(IslandTextScale.stepped(textPercent, by: steps))
        } label: {
            Image(systemName: icon).font(.system(size: metrics.type(10), weight: .semibold))
                .frame(width: CGFloat(AppearancePanel.minimumRow), height: rowHeight)
                .background(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Color(palette.border), lineWidth: 0.5))
                .contentShape(Rectangle())
        }
        .buttonStyle(.islandPress)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
    }

    private var glassSwitch: some View {
        let on = glass && IslandGlass.isAvailable
        return Button {
            setGlass(!on)
        } label: {
            Capsule().fill(on ? Color(palette.accent) : Color(palette.textTertiary).opacity(0.45))
                .frame(width: 30, height: 17)
                .overlay(alignment: on ? .trailing : .leading) { Circle().fill(.white).padding(2) }
                .frame(width: 34, height: rowHeight)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!IslandGlass.isAvailable)
        .opacity(IslandGlass.isAvailable ? 1 : 0.4)
        .accessibilityLabel("Liquid Glass")
        .accessibilityValue(on ? "ligado" : "desligado")
        .accessibilityAddTraits(.isToggle)
    }

    private func button(_ title: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: CGFloat(metrics.metaSize), weight: .medium)).foregroundStyle(Color(palette.accent))
                .lineLimit(1).minimumScaleFactor(0.7)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity)
                .frame(height: rowHeight)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color(palette.accent).opacity(0.12)))
                .contentShape(Rectangle())
        }
        .buttonStyle(.islandPress)
        .help(help)
    }
}
