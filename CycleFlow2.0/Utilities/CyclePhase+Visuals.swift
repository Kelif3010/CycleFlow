import SwiftUI

extension CyclePhase {
    var symbolName: String {
        switch self {
        case .menstruation: return "drop.fill"
        case .follicular: return "leaf.fill"
        case .ovulation: return "sparkles"
        case .luteal: return "moon.stars.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .menstruation: return Color(red: 0.84, green: 0.23, blue: 0.32)
        case .follicular: return Color(red: 0.18, green: 0.68, blue: 0.55)
        case .ovulation: return Color(red: 1.0, green: 0.66, blue: 0.16)
        case .luteal: return Color(red: 0.48, green: 0.36, blue: 0.82)
        }
    }

    var secondaryColor: Color {
        switch self {
        case .menstruation: return Color(red: 0.98, green: 0.82, blue: 0.84)
        case .follicular: return Color(red: 0.84, green: 0.98, blue: 0.93)
        case .ovulation: return Color(red: 1.0, green: 0.92, blue: 0.72)
        case .luteal: return Color(red: 0.88, green: 0.84, blue: 0.98)
        }
    }

    var surfaceGradient: LinearGradient {
        LinearGradient(
            colors: [accentColor, secondaryColor],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var bodyImpact: String {
        switch self {
        case .menstruation:
            String(localized: "phase.detail.bodyImpact.menstruation")
        case .follicular:
            String(localized: "phase.detail.bodyImpact.follicular")
        case .ovulation:
            String(localized: "phase.detail.bodyImpact.ovulation")
        case .luteal:
            String(localized: "phase.detail.bodyImpact.luteal")
        }
    }

    var trainingFocus: String {
        switch self {
        case .menstruation:
            String(localized: "phase.detail.trainingFocus.menstruation")
        case .follicular:
            String(localized: "phase.detail.trainingFocus.follicular")
        case .ovulation:
            String(localized: "phase.detail.trainingFocus.ovulation")
        case .luteal:
            String(localized: "phase.detail.trainingFocus.luteal")
        }
    }
}
