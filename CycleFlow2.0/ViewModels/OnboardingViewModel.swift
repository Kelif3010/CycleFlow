import Foundation
import Observation

@MainActor
@Observable
final class OnboardingViewModel {
    enum Step: Int, CaseIterable, Identifiable {
        case welcome
        case setup
        case lastStart
        case `import`
        case health

        var id: Int { rawValue }

        var phase: CyclePhase {
            switch self {
            case .welcome: return .follicular
            case .setup: return .ovulation
            case .lastStart: return .menstruation
            case .import: return .luteal
            case .health: return .follicular
            }
        }
    }

    var currentStep: Step = .welcome
    var cycleLength: Double
    var periodDuration: Double
    var lastPeriodStartDate: Date
    var wantsHealthSync = false

    init(settings: CycleSettings) {
        cycleLength = Double(settings.manualCycleLength ?? 29)
        periodDuration = Double(settings.manualPeriodDuration ?? 5)
        lastPeriodStartDate = settings.lastPeriodStartDate
        wantsHealthSync = settings.healthKitSyncEnabled
    }

    var isFirstStep: Bool {
        currentStep == .welcome
    }

    var isLastStep: Bool {
        currentStep == .health
    }

    var progressValue: Double {
        Double(currentStep.rawValue + 1) / Double(Step.allCases.count)
    }

    var continueTitle: String {
        isLastStep ? String(localized: "onboarding.finish") : String(localized: "onboarding.continue")
    }

    var cycleLengthValue: Int {
        Int(cycleLength.rounded())
    }

    var periodDurationValue: Int {
        Int(periodDuration.rounded())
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
}
