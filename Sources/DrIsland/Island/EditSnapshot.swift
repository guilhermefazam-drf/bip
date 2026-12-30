import DrIslandCore

/// Everything the «Editar» mode can change, as it was when it was entered, for «Cancelar» and «Repor».
struct EditSnapshot: Equatable {
    let layout: IslandLayoutConfig
    let cardOptions: [IslandBlock: Bool]
    let theme: IslandTheme
    let style: IslandStyle
    let density: IslandDensity
    let textPercent: Double
    let glass: Bool
}
