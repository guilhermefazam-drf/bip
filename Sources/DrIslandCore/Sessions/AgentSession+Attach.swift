extension AgentSession {
    /// The command that opens a session of the background in a terminal. The user pastes it into a shell, so an id with
    /// anything but letters, digits and hyphens, or that would read as an option, gives none.
    public var attachCommand: String? {
        guard let attachID, let first = attachID.first, first != "-",
            attachID.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") })
        else { return nil }
        return "claude attach \(attachID)"
    }
}
