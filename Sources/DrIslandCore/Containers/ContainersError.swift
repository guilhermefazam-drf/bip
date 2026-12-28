public enum ContainersError: Error, Equatable {
    /// There is no `docker` on this Mac.
    case notInstalled
    case runtimeStopped(ContainerRuntime)
    /// The runtime is there but does not answer (often while it starts).
    case timedOut
    /// The id or name is not one Docker could have given, so it was never sent (see `DockerCommand`).
    case refused(String)
    case failed(String)

    /// For the card's rows.
    public var message: String {
        switch self {
        case .notInstalled: "Docker não encontrado"
        case .runtimeStopped(let runtime): "\(runtime.title) parado"
        case .timedOut: "O Docker não responde"
        case .refused: "Nome não permitido"
        case .failed(let reason): reason
        }
    }
}
