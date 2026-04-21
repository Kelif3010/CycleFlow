import Foundation

enum FlowIntensity: String, Codable, CaseIterable, Identifiable {
    case spotting = "spotting"
    case light = "light"
    case medium = "medium"
    case heavy = "heavy"
    case veryHeavy = "very_heavy"

    var id: String { rawValue }

    nonisolated var localizedName: String {
        switch self {
        case .spotting:
            String(localized: "flow.spotting.name")
        case .light:
            String(localized: "flow.light.name")
        case .medium:
            String(localized: "flow.medium.name")
        case .heavy:
            String(localized: "flow.heavy.name")
        case .veryHeavy:
            String(localized: "flow.very_heavy.name")
        }
    }
}

enum CyclePhase: String, Codable, CaseIterable, Identifiable {
    case menstruation = "menstruation"
    case follicular = "follicular"
    case ovulation = "ovulation"
    case luteal = "luteal"

    var id: String { rawValue }

    nonisolated var localizedName: String {
        switch self {
        case .menstruation:
            String(localized: "phase.menstruation")
        case .follicular:
            String(localized: "phase.follicular")
        case .ovulation:
            String(localized: "phase.ovulation")
        case .luteal:
            String(localized: "phase.luteal")
        }
    }

    nonisolated var energyScore: Int {
        switch self {
        case .menstruation: return 20
        case .follicular: return 72
        case .ovulation: return 100
        case .luteal: return 55
        }
    }

    nonisolated var strengthScore: Int {
        switch self {
        case .menstruation: return 25
        case .follicular: return 68
        case .ovulation: return 100
        case .luteal: return 48
        }
    }

    var gymTip: String {
        switch self {
        case .menstruation:
            String(localized: "gym.tip.menstruation")
        case .follicular:
            String(localized: "gym.tip.follicular")
        case .ovulation:
            String(localized: "gym.tip.ovulation")
        case .luteal:
            String(localized: "gym.tip.luteal")
        }
    }

    var heroSummary: String {
        switch self {
        case .menstruation:
            String(localized: "hero.summary.menstruation")
        case .follicular:
            String(localized: "hero.summary.follicular")
        case .ovulation:
            String(localized: "hero.summary.ovulation")
        case .luteal:
            String(localized: "hero.summary.luteal")
        }
    }
}

enum Symptom: String, Codable, CaseIterable, Identifiable {
    case cramps = "cramps"
    case bloating = "bloating"
    case headache = "headache"
    case backPain = "back_pain"
    case breastTenderness = "breast_tenderness"
    case fatigue = "fatigue"
    case acne = "acne"
    case nausea = "nausea"

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .cramps:
            String(localized: "symptom.cramps.name")
        case .bloating:
            String(localized: "symptom.bloating.name")
        case .headache:
            String(localized: "symptom.headache.name")
        case .backPain:
            String(localized: "symptom.back_pain.name")
        case .breastTenderness:
            String(localized: "symptom.breast_tenderness.name")
        case .fatigue:
            String(localized: "symptom.fatigue.name")
        case .acne:
            String(localized: "symptom.acne.name")
        case .nausea:
            String(localized: "symptom.nausea.name")
        }
    }
}

enum Mood: String, Codable, CaseIterable, Identifiable {
    case happy = "happy"
    case calm = "calm"
    case sensitive = "sensitive"
    case irritable = "irritable"
    case anxious = "anxious"
    case sad = "sad"
    case energized = "energized"

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .happy:
            String(localized: "mood.happy.name")
        case .calm:
            String(localized: "mood.calm.name")
        case .sensitive:
            String(localized: "mood.sensitive.name")
        case .irritable:
            String(localized: "mood.irritable.name")
        case .anxious:
            String(localized: "mood.anxious.name")
        case .sad:
            String(localized: "mood.sad.name")
        case .energized:
            String(localized: "mood.energized.name")
        }
    }
}

enum ConfidenceLevel: String, Codable, CaseIterable, Identifiable {
    case high
    case medium
    case low

    var id: String { rawValue }

    var localizedDescription: String {
        switch self {
        case .high:
            String(localized: "confidence.high")
        case .medium:
            String(localized: "confidence.medium")
        case .low:
            String(localized: "confidence.low")
        }
    }
}

enum CycleCalculationMode: String, Codable, CaseIterable, Identifiable {
    case automatic
    case manual

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .automatic:
            String(localized: "settings.calculation.mode.automatic")
        case .manual:
            String(localized: "settings.calculation.mode.manual")
        }
    }

    var localizedDescription: String {
        switch self {
        case .automatic:
            String(localized: "settings.calculation.mode.automatic.body")
        case .manual:
            String(localized: "settings.calculation.mode.manual.body")
        }
    }
}

enum TodaySection: String, Codable, CaseIterable, Identifiable {
    case timeline
    case phases
    case metrics
    case quickStats
    case recentEntries
    case nutrition

    var id: String { rawValue }

    /// All sections in preferred display order (user can reorder/hide via settings).
    nonisolated static var defaultOrder: [TodaySection] {
        [.recentEntries, .nutrition, .quickStats, .timeline, .phases, .metrics]
    }

    /// Sections hidden by default for a clean first-launch experience.
    nonisolated static var defaultHidden: [TodaySection] {
        [.nutrition, .quickStats, .timeline, .phases, .metrics]
    }

    var localizedTitle: String {
        switch self {
        case .timeline:
            String(localized: "today.timeline.title")
        case .phases:
            String(localized: "today.phases.title")
        case .metrics:
            String(localized: "today.metrics")
        case .quickStats:
            String(localized: "today.quickStats")
        case .recentEntries:
            String(localized: "today.recentEntries")
        case .nutrition:
            String(localized: "today.nutrition.title", defaultValue: "Ernährung")
        }
    }

    var localizedDescription: String {
        switch self {
        case .timeline:
            String(localized: "today.customize.timeline")
        case .phases:
            String(localized: "today.customize.phases")
        case .metrics:
            String(localized: "today.customize.metrics")
        case .quickStats:
            String(localized: "today.customize.quickStats")
        case .recentEntries:
            String(localized: "today.customize.recentEntries")
        case .nutrition:
            String(localized: "today.customize.nutrition", defaultValue: "Ernährungstipp für die aktuelle Zyklusphase")
        }
    }

    var symbolName: String {
        switch self {
        case .timeline:
            "chart.bar.xaxis"
        case .phases:
            "square.grid.2x2"
        case .metrics:
            "bolt.heart"
        case .quickStats:
            "gauge.with.dots.needle.33percent"
        case .recentEntries:
            "clock.arrow.circlepath"
        case .nutrition:
            "leaf.fill"
        }
    }
}

enum WorkoutType: String, Codable, CaseIterable, Identifiable {
    case strength = "strength"
    case cardio = "cardio"
    case mobility = "mobility"
    case cycling = "cycling"
    case hiit = "hiit"
    case other = "other"

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .strength: String(localized: "workout.type.strength")
        case .cardio: String(localized: "workout.type.cardio")
        case .mobility: String(localized: "workout.type.mobility")
        case .cycling: String(localized: "workout.type.cycling")
        case .hiit: String(localized: "workout.type.hiit")
        case .other: String(localized: "workout.type.other")
        }
    }

    var emoji: String {
        switch self {
        case .strength: "🏋️"
        case .cardio: "🏃"
        case .mobility: "🧘"
        case .cycling: "🚴"
        case .hiit: "🔥"
        case .other: "💪"
        }
    }
}

enum WorkoutFeel: String, Codable, CaseIterable, Identifiable {
    case strong = "strong"
    case normal = "normal"
    case weak = "weak"

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .strong: String(localized: "workout.feel.strong")
        case .normal: String(localized: "workout.feel.normal")
        case .weak: String(localized: "workout.feel.weak")
        }
    }
}

enum TrainingGoal: String, Codable, CaseIterable, Identifiable {
    case strength = "strength"
    case endurance = "endurance"
    case generalFitness = "general_fitness"
    case reentry = "reentry"

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .strength: String(localized: "trainingGoal.strength.name", defaultValue: "Kraft & Aufbau")
        case .endurance: String(localized: "trainingGoal.endurance.name", defaultValue: "Ausdauer & Cardio")
        case .generalFitness: String(localized: "trainingGoal.generalFitness.name", defaultValue: "Allgemeine Fitness")
        case .reentry: String(localized: "trainingGoal.reentry.name", defaultValue: "Wiedereinstieg")
        }
    }

    var icon: String {
        switch self {
        case .strength: "figure.strengthtraining.traditional"
        case .endurance: "figure.run"
        case .generalFitness: "sparkles"
        case .reentry: "leaf"
        }
    }

    var localizedDescription: String {
        switch self {
        case .strength:
            String(localized: "trainingGoal.strength.desc", defaultValue: "Muskelaufbau, Grundübungen und progressive Belastung.")
        case .endurance:
            String(localized: "trainingGoal.endurance.desc", defaultValue: "Laufen, Radfahren, Schwimmen oder andere Ausdauersportarten.")
        case .generalFitness:
            String(localized: "trainingGoal.generalFitness.desc", defaultValue: "Abwechslung und Vielfalt — Kraft, Cardio und Beweglichkeit gemischt.")
        case .reentry:
            String(localized: "trainingGoal.reentry.desc", defaultValue: "Sanfter Einstieg oder Rückkehr nach einer Pause — in deinem Tempo.")
        }
    }
}

enum DecisionFeedbackKind: String, Codable, CaseIterable, Identifiable {
    case tooEasy = "too_easy"
    case justRight = "just_right"
    case tooHard = "too_hard"

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .tooEasy: String(localized: "feedback.kind.tooEasy", defaultValue: "Zu leicht")
        case .justRight: String(localized: "feedback.kind.justRight", defaultValue: "Genau richtig")
        case .tooHard: String(localized: "feedback.kind.tooHard", defaultValue: "Zu intensiv")
        }
    }

    var icon: String {
        switch self {
        case .tooEasy: "chevron.down.circle"
        case .justRight: "checkmark.circle"
        case .tooHard: "flame.fill"
        }
    }
}
