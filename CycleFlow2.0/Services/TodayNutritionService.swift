import Foundation

struct TodayNutritionGuidance {
    let summary: String
    let nutritionFocus: String
    let supplementHint: String
    let watchout: String
    let disclaimer: String
}

struct TodayNutritionService {
    func guidance(for phase: CyclePhase) -> TodayNutritionGuidance {
        TodayNutritionGuidance(
            summary: summary(for: phase),
            nutritionFocus: nutritionFocus(for: phase),
            supplementHint: supplementHint(for: phase),
            watchout: watchout(for: phase),
            disclaimer: String(localized: "today.nutrition.disclaimer")
        )
    }

    private func summary(for phase: CyclePhase) -> String {
        switch phase {
        case .menstruation:
            String(localized: "today.nutrition.menstruation.summary")
        case .follicular:
            String(localized: "today.nutrition.follicular.summary")
        case .ovulation:
            String(localized: "today.nutrition.ovulation.summary")
        case .luteal:
            String(localized: "today.nutrition.luteal.summary")
        }
    }

    private func nutritionFocus(for phase: CyclePhase) -> String {
        switch phase {
        case .menstruation:
            String(localized: "today.nutrition.menstruation.food")
        case .follicular:
            String(localized: "today.nutrition.follicular.food")
        case .ovulation:
            String(localized: "today.nutrition.ovulation.food")
        case .luteal:
            String(localized: "today.nutrition.luteal.food")
        }
    }

    private func supplementHint(for phase: CyclePhase) -> String {
        switch phase {
        case .menstruation:
            String(localized: "today.nutrition.menstruation.supplement")
        case .follicular:
            String(localized: "today.nutrition.follicular.supplement")
        case .ovulation:
            String(localized: "today.nutrition.ovulation.supplement")
        case .luteal:
            String(localized: "today.nutrition.luteal.supplement")
        }
    }

    private func watchout(for phase: CyclePhase) -> String {
        switch phase {
        case .menstruation:
            String(localized: "today.nutrition.menstruation.watchout")
        case .follicular:
            String(localized: "today.nutrition.follicular.watchout")
        case .ovulation:
            String(localized: "today.nutrition.ovulation.watchout")
        case .luteal:
            String(localized: "today.nutrition.luteal.watchout")
        }
    }
}
