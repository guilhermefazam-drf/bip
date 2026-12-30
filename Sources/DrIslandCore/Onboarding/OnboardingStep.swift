/// The assistant's pages, in order. The recovery of a saved setup comes before them and is not one of them.
public enum OnboardingStep: Int, CaseIterable, Sendable {
    case welcome, connections, storage, cards, profiles, summary

    public var title: String {
        switch self {
        case .welcome: "Boas-vindas"
        case .connections: "Ligações"
        case .storage: "Onde guardar"
        case .cards: "O que mostrar"
        case .profiles: "Perfis"
        case .summary: "Resumo"
        }
    }

    public var next: OnboardingStep? { OnboardingStep(rawValue: rawValue + 1) }
    public var previous: OnboardingStep? { OnboardingStep(rawValue: rawValue - 1) }
}
