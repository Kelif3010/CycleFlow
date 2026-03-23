import Foundation
import Observation

@MainActor
@Observable
final class OnboardingViewModel {
    enum Step: Int, CaseIterable, Identifiable {
        case welcome
        case setup
        case lastStart
        case health
        case preview
        case celebration
        case trainingGoal

        var id: Int { rawValue }

        var phase: CyclePhase {
            switch self {
            case .welcome: return .follicular
            case .setup: return .ovulation
            case .lastStart: return .menstruation
            case .health: return .follicular
            case .preview: return .ovulation
            case .celebration: return .follicular
            case .trainingGoal: return .ovulation
            }
        }
    }

    enum QuickWinFocus {
        case push
        case moderate
        case recovery

        var title: String {
            switch self {
            case .push:
                return String(localized: "today.decision.kind.push", defaultValue: "Push")
            case .moderate:
                return String(localized: "today.decision.kind.moderate", defaultValue: "Moderat")
            case .recovery:
                return String(localized: "today.decision.kind.recovery", defaultValue: "Recovery")
            }
        }

        var summary: String {
            switch self {
            case .push:
                return String(
                    localized: "onboarding.preview.focus.push",
                    defaultValue: "Heute wirkt dein Zyklus eher wie ein guter Tag für Intensität und klare Hauptsätze."
                )
            case .moderate:
                return String(
                    localized: "onboarding.preview.focus.moderate",
                    defaultValue: "Heute passt kontrolliertes Volumen besser als All-out. Genau dafür ist dein Today-Tab da."
                )
            case .recovery:
                return String(
                    localized: "onboarding.preview.focus.recovery",
                    defaultValue: "Heute ist Entlastung ein echter Fortschritt. CycleFlow zeigt dir das künftig direkt morgens an."
                )
            }
        }
    }

    struct PreviewSnapshot {
        let phase: CyclePhase
        let cycleDay: Int
        let focus: QuickWinFocus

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
    var knowsCycleLength: Bool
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

        self.knowsCycleLength = settings.manualCycleLength != nil
        self.cycleLength = safeCycleLength
        self.periodDuration = safePeriodDuration
        self.lastPeriodStartDate = settings.lastPeriodStartDate
        self.wantsHealthSync = settings.healthKitSyncEnabled
    }

    var isFirstStep: Bool {
        currentStep == .welcome
    }

    var isLastStep: Bool {
        currentStep == .trainingGoal
    }

    var progressValue: Double {
        Double(currentStep.rawValue + 1) / Double(Step.allCases.count)
    }

    var continueTitle: String {
        switch currentStep {
        case .trainingGoal:
            return String(localized: "onboarding.cta.letsGo", defaultValue: "Los geht's")
        default:
            return String(localized: "onboarding.continue")
        }
    }

    var cycleLengthValue: Int {
        cycleLength
    }

    var periodDurationValue: Int {
        periodDuration
    }

    var previewSnapshot: PreviewSnapshot {
        let safeCycleLength = min(
            max(cycleLength, Self.cycleLengthRange.lowerBound),
            Self.cycleLengthRange.upperBound
        )
        let safePeriodDuration = min(
            max(periodDuration, Self.periodDurationRange.lowerBound),
            min(Self.periodDurationRange.upperBound, safeCycleLength)
        )
        let cycleDay = calculator.cycleDay(
            from: lastPeriodStartDate,
            cycleLength: safeCycleLength
        )
        let phase = calculator.phase(
            cycleDay: cycleDay,
            periodDuration: safePeriodDuration,
            cycleLength: safeCycleLength
        )
        let focus: QuickWinFocus

        switch phase {
        case .menstruation:
            focus = .recovery
        case .follicular:
            focus = .moderate
        case .ovulation:
            focus = .push
        case .luteal:
            focus = .moderate
        }

        return PreviewSnapshot(
            phase: phase,
            cycleDay: cycleDay,
            focus: focus
        )
    }

    func goToNextStep() {
        guard let next = Step(rawValue: currentStep.rawValue + 1) else {
            return
        }

        currentStep = next
    }

    func goToPreviousStep() {
        guard let previous = Step(rawValue: currentStep.rawValue - 1) else {
            return
        }

        currentStep = previous
    }

    func updateCycleLength(_ newValue: Int) {
        cycleLength = min(
            max(newValue, Self.cycleLengthRange.lowerBound),
            Self.cycleLengthRange.upperBound
        )
        periodDuration = min(periodDuration, cycleLength)
    }

    func updatePeriodDuration(_ newValue: Int) {
        periodDuration = min(
            max(newValue, Self.periodDurationRange.lowerBound),
            min(Self.periodDurationRange.upperBound, cycleLength)
        )
    }

    func setKnowsCycleLength(_ knowsCycleLength: Bool) {
        self.knowsCycleLength = knowsCycleLength

        if knowsCycleLength == false {
            updateCycleLength(Self.defaultCycleLength)
        }
    }
}
