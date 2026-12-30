import Foundation

/// Something the island's cards need, and whether this Mac has it.
public struct Requirement: Equatable, Sendable {
    public enum Service: String, CaseIterable, Sendable {
        case github, claude, jira

        public var title: String {
            switch self {
            case .github: "GitHub"
            case .claude: "Claude"
            case .jira: "Jira"
            }
        }

        /// Where its information comes from, told to the person before they connect it.
        public var source: String {
            switch self {
            case .github:
                "Os pull requests vêm da ferramenta `gh` deste Mac, com a sessão que já lá tens. Só leitura; "
                    + "a app não guarda o teu token."
            case .claude:
                "O uso vem da Anthropic, com a sessão do Claude Code que está no Keychain deste Mac. "
                    + "Os custos são calculados a partir dos registos locais."
            case .jira:
                "As tasks e a sprint vêm da API do teu site Jira, com o teu email e um token guardado no Keychain. "
                    + "Só leitura: nada é criado nem alterado."
            }
        }
    }

    public enum State: Equatable, Sendable {
        case checking, ready, missingTool, signedOut, missingPermission
        case failed(String)
    }

    public let service: Service
    public var state: State

    public init(_ service: Service, _ state: State) {
        self.service = service
        self.state = state
    }

    public var message: String {
        switch (service, state) {
        case (_, .checking): "A verificar…"
        case (_, .ready): "Pronto"
        case (.github, .missingTool): "O gh não está instalado"
        case (.claude, .missingTool): "O Claude Code não está instalado"
        case (.jira, .missingTool): "Jira indisponível"
        case (.jira, .signedOut): "Falta o site, o email ou o token, ou não são válidos"
        case (_, .signedOut): "Sem sessão iniciada"
        case (_, .missingPermission): "Falta a permissão para gists"
        case (_, .failed(let why)): why
        }
    }

    /// What to run in the Terminal to fix it, when there is such a command. The app only copies it.
    public var command: String? {
        switch (service, state) {
        case (.github, .missingTool): "brew install gh"
        case (.github, .signedOut): "gh auth login"
        case (.github, .missingPermission): "gh auth refresh -s gist"
        case (.claude, .missingTool): "brew install --cask claude-code"
        case (.claude, .signedOut): "claude"
        default: nil
        }
    }

    public static func github(_ error: GitHubError) -> State {
        switch error {
        case .notInstalled: .missingTool
        case .notAuthenticated: .signedOut
        case .failed(let line) where line.contains("404") || line.contains("403"): .missingPermission
        case .failed(let line): .failed(line)
        case .invalidResponse, .notReadOnly: .failed("Resposta inesperada do GitHub")
        }
    }

    /// - Parameter installed: whether the `claude` command was found. A valid login counts even when it was not.
    public static func claude(_ error: UsageError, installed: Bool) -> State {
        switch error {
        case .noCredentials: installed ? .signedOut : .missingTool
        case .unauthorized: .signedOut
        case .rateLimited: .ready  // the login was accepted
        case .network: .failed("Sem ligação à Anthropic")
        case .http(let code): .failed("A Anthropic respondeu com o erro \(code)")
        case .invalidResponse: .failed("Resposta inesperada da Anthropic")
        }
    }

    public static func jira(_ error: JiraError) -> State {
        switch error {
        case .notConfigured, .unauthorized: .signedOut
        case .rateLimited: .ready
        case .invalidSite: .failed("Site inválido (ex.: empresa.atlassian.net)")
        case .network: .failed("Sem ligação ao Jira")
        case .http(let code): .failed("O Jira respondeu com o erro \(code)")
        case .invalidResponse, .readOnly: .failed("Resposta inesperada do Jira")
        }
    }
}
