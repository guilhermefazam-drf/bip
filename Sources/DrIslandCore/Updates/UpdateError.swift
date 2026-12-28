/// Why the latest version could not be read.
public enum UpdateError: Error, Equatable, Sendable {
    case offline, rateLimited, unavailable, invalidResponse

    /// Said when the user asked for the check.
    public var message: String {
        switch self {
        case .offline: "Sem ligação à internet."
        case .rateLimited: "O GitHub limitou os pedidos desta rede. Tenta mais tarde."
        case .unavailable, .invalidResponse: "O GitHub não respondeu como esperado."
        }
    }
}
