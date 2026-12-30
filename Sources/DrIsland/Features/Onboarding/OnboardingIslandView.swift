import DrIslandCore
import SwiftUI

/// The assistant inside the island: the recovery screen when there is a backup, otherwise one step at a time. The cards
/// step is not here: the island shows its «Editar» mode for it, with `OnboardingFooter` under it.
struct OnboardingIslandView: View {
    let store: OnboardingStore

    static let width: CGFloat = 640
    static let height: CGFloat = 500

    var body: some View {
        Group {
            switch store.recovery {
            case .looking:
                VStack(spacing: 12) {
                    ProgressView()
                    Text("A procurar uma configuração tua…").font(.title3)
                    Button("Saltar") { store.startFresh() }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .none: steps
            default: RecoveryStep(store: store)
            }
        }
        .frame(height: Self.height)
        .tint(OnboardingTheme.accent)
    }

    private var steps: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(heading.title).font(.system(size: 20, weight: .bold, design: .rounded)).accessibilityAddTraits(.isHeader)
                Text(heading.subtitle).foregroundStyle(.secondary)
            }
            ScrollView {
                content.padding(2)
            }
            .defaultScrollAnchor(.top)
            // A new step starts at its top, not where the last one was left.
            .id(store.step)
            OnboardingFooter(store: store)
        }
    }

    private var heading: (title: String, subtitle: String) {
        switch store.step {
        case .welcome: ("Olá!", "O teu dia de trabalho, aqui na ilha.")
        case .connections: ("Ligações", "Vê o que já está pronto e o que falta.")
        case .storage: ("Onde guardar", "O teu histórico e a tua configuração.")
        case .cards: ("O que mostrar", "Escolhe os cards e o aspeto da ilha.")
        case .profiles: ("Perfis", "Uma ilha para cada tipo de trabalho.")
        case .summary: ("Está tudo pronto", "Um último olhar ao que escolheste.")
        }
    }

    @ViewBuilder private var content: some View {
        if let service = store.help {
            HelpGuideView(service: service) { store.help = nil }
        } else {
            switch store.step {
            case .welcome: WelcomeStep()
            case .connections: ConnectionsStep(store: store)
            case .storage: StorageStep(store: store)
            case .cards: EmptyView()
            case .profiles: ProfilesStep()
            case .summary: SummaryStep(store: store)
            }
        }
    }
}
