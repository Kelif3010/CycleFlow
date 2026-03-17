import Foundation

struct TodayTrainingGuidance {
    let title: String
    let summary: String
    let recommendedSession: String
    let watchout: String
    let confidenceNote: String
}

struct TodayCoachingService {
    func guidance(for phase: CyclePhase, confidence: ConfidenceLevel) -> TodayTrainingGuidance {
        TodayTrainingGuidance(
            title: focusTitle(for: phase),
            summary: focusSummary(for: phase),
            recommendedSession: recommendedSession(for: phase),
            watchout: watchout(for: phase),
            confidenceNote: confidenceNote(for: confidence)
        )
    }

    private func focusTitle(for phase: CyclePhase) -> String {
        switch phase {
        case .menstruation:
            String(localized: "today.coaching.focus.menstruation.title")
        case .follicular:
            String(localized: "today.coaching.focus.follicular.title")
        case .ovulation:
            String(localized: "today.coaching.focus.ovulation.title")
        case .luteal:
            String(localized: "today.coaching.focus.luteal.title")
        }
    }

    private func focusSummary(for phase: CyclePhase) -> String {
        switch phase {
        case .menstruation:
            String(localized: "today.coaching.focus.menstruation.summary")
        case .follicular:
            String(localized: "today.coaching.focus.follicular.summary")
        case .ovulation:
            String(localized: "today.coaching.focus.ovulation.summary")
        case .luteal:
            String(localized: "today.coaching.focus.luteal.summary")
        }
    }

    private func recommendedSession(for phase: CyclePhase) -> String {
        switch phase {
        case .menstruation:
            String(localized: "today.coaching.focus.menstruation.recommended")
        case .follicular:
            String(localized: "today.coaching.focus.follicular.recommended")
        case .ovulation:
            String(localized: "today.coaching.focus.ovulation.recommended")
        case .luteal:
            String(localized: "today.coaching.focus.luteal.recommended")
        }
    }

    private func watchout(for phase: CyclePhase) -> String {
        switch phase {
        case .menstruation:
            String(localized: "today.coaching.focus.menstruation.watchout")
        case .follicular:
            String(localized: "today.coaching.focus.follicular.watchout")
        case .ovulation:
            String(localized: "today.coaching.focus.ovulation.watchout")
        case .luteal:
            String(localized: "today.coaching.focus.luteal.watchout")
        }
    }

    private func confidenceNote(for confidence: ConfidenceLevel) -> String {
        switch confidence {
        case .high:
            String(localized: "today.coaching.confidence.high")
        case .medium:
            String(localized: "today.coaching.confidence.medium")
        case .low:
            String(localized: "today.coaching.confidence.low")
        }
    }
}
