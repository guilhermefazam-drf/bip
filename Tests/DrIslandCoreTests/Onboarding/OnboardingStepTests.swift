import Testing

@testable import DrIslandCore

@Suite struct OnboardingStepTests {
    @Test func stepsGoFromWelcomeToSummaryAndBack() {
        var steps: [OnboardingStep] = [.welcome]
        while let next = steps.last?.next { steps.append(next) }
        #expect(steps == OnboardingStep.allCases)
        #expect(OnboardingStep.welcome.previous == nil)
        #expect(OnboardingStep.summary.previous == .profiles)
    }
}
