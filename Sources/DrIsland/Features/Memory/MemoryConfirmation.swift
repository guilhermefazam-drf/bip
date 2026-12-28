import DrIslandCore

/// An action of the memory card that waits for a second click.
struct MemoryConfirmation: Equatable {
    /// `MemoryApp.id`.
    let app: String
    let action: MemoryAction
}
