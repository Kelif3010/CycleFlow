import Foundation
import Observation

@MainActor
@Observable
final class OnboardingViewModel {
    enum Step: Int, CaseIterable, Identifiable {
        case welcome
        case cycleLength
        case periodDuration
        case lastStart
        case health
        case trainingGoal

        var id: Int { rawValue }

        var phase: CyclePhase {
            switch self {
            case .welcome:        return .follicular
            case .cycleLength:    return .ovulation
            case .periodDuration: return .ovulation
            case .lastStart:      return .menstruation
            case .health:         return .follicular
            case .trainingGoal:   return .ovulation
            }
        }
    }

    struct PreviewSnapshot {
        let phase: CyclePhase
        let cycleDay: Int
        let focusTitle: String

        var cycleDayLabel: String {
            String(
                format: String(localized: "calendar.detail.cycleDay"),
                locale: .current,
                cycleDay
            )
        }
    }

    private static let defaultCycleLength = 28
    private static let cycleLengthRange = 21...45
    private static let periodDurationRange = 1...14

    private let calculator = CycleCalculator()

    var currentStep: Step = .welcome
    var cycleLength: Int
    var periodDuration: Int
    var lastPeriodStartDate: Date
    var wantsHealthSync = false
    var selectedTrainingGoal: TrainingGoal = .generalFitness

    init(settings: CycleSettings) {
        let initialCycleLength = settings.manualCycleLength ?? Self.defaultCycleLength
        let initialPeriodDuration = settings.manualPeriodDuration ?? 5

        let safeCycleLength = min(
            max(initialCycleLength, Self.cycleLengthRange.lowerBound),
            Self.cycleLengthRange.upperBound
        )
        let safePeriodDuration = min(
            max(initialPeriodDuration, Self.periodDurationRange.lowerBound),
            min(Self.periodDurationRange.upperBound, safeCycleLength)
        )

        self.cycleLength = safeCycleLength
        self.periodDuration = safePeriodDuration
        self.lastPeriodStartDate = settings.lastPeriodStartDate
        self.wantsHealthSync = settings.healthKitSyncEnabled
    }

    var isFirstStep: Bool { currentStep == .welcome }
    var isLastStep: Bool  { currentStep == .trainingGoal }

    var progressValue: Double {
        Double(currentStep.rawValue + 1) / Double(Step.allCases.count)
    }

    var continueTitle: String {
        switch currentStep {
        case .welcome:
            return String(localized: "onboarding.welcome.cta", defaultValue: "Loslegen")
        case .trainingGoal:
            return String(localized: "onboarding.cta.finish", defaultValue: "Fertig")
        default:
            return String(localized: "onboarding.continue")
        }
    }

    var cycleLengthValue: Int  { cycleLength }
    var periodDurationValue: Int { periodDuration }

    var cycleLengthRange: ClosedRange<Int>   { Self.cycleLengthRange }
    var periodDurationRange: ClosedRange<Int> {
        Self.periodDurationRange.lowerBound...min(Self.periodDurationRange.upperBound, cycleLength)
    }

    var previewSnapshot: PreviewSnapshot {
        let safeCycleLength = clamp(cycleLength, in: Self.cycleLengthRange)
        let safePeriodDuration = clamp(periodDuration, in: Self.periodDurationRange.lowerBound...min(Self.periodDurationRange.upperBound, safeCycleLength))
        let cycleDay = calculator.cycleDay(from: lastPeriodStartDate, cycleLength: safeCycleLength)
        let phase = calculator.phase(cycleDay: cycleDay, periodDuration: safePeriodDuration, cycleLength: safeCycleLength)

        let focusTitle: String = switch phase {
        case .menstruation: String(localized: "today.decision.kind.recovery", defaultValue: "Recovery")
        case .follicular:   String(localized: "today.decision.kind.moderate", defaultValue: "Moderat")
        case .ovulation:    String(localized: "today.decision.kind.push",     defaultValue: "Push")
        case .luteal:       String(localized: "today.decision.kind.moderate", defaultValue: "Moderat")
        }

        return PreviewSnapshot(phase: phase, cycleDay: cycleDay, focusTitle: focusTitle)
    }

    func goToNextStep() {
        guard let next = Step(rawValue: currentStep.rawValue + 1) else { return }
        currentStep = next
    }

    func goToPreviousStep() {
        guard let previous = Step(rawValue: currentStep.rawValue - 1) else { return }
        currentStep = previous
    }

    func updateCycleLength(_ newValue: Int) {
        cycleLength = clamp(newValue, in: Self.cycleLengthRange)
        periodDuration = min(periodDuration, cycleLength)
    }

    func updatePeriodDuration(_ newValue: Int) {
        periodDuration = clamp(newValue, in: Self.periodDurationRange.lowerBound...min(Self.periodDurationRange.upperBound, cycleLength))
    }

    func resetCycleLength() {
        updateCycleLength(Self.defaultCycleLength)
    }

    // MARK: - Private

    private func clamp(_ value: Int, in range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }
}
