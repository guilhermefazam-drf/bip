extension PRChange {
    /// The alert for a session whose state just changed; nil while it only works. Its name goes in `title`, which the
    /// island shows, and never in `message`, which is what a macOS notification says.
    public init?(session: AgentSession) {
        let kind: Kind
        switch session.state {
        case .waiting: kind = .sessionWaiting
        case .done: kind = .sessionDone
        case .failed: kind = .sessionFailed
        case .working: return nil
        }
        self.init(prID: session.id, ref: session.project, title: session.name ?? "", kind: kind)
    }
}
