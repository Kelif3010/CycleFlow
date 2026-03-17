import Foundation

enum FlowIntensity: String, Codable, CaseIterable, Identifiable {
    case spotting = "spotting"
    case light = "light"
    case medium = "medium"
    case heavy = "heavy"
    case veryHeavy = "very_heavy"

    var id: String { rawValue }

    var localizedName: String {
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

    var localizedName: String {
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

    var energyScore: Int {
        switch self {
        case .menstruation: return 20
        case .follicular: return 72
        case .ovulation: return 100
        case .luteal: return 55
        }
    }

    var strengthScore: Int {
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

enum ConfidenceLevel: String, CaseIterable, Identifiable {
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

    var id: String { rawValue }

    static var defaultOrder: [TodaySection] {
        [.timeline, .phases, .metrics, .quickStats, .recentEntries]
    }

    var localizedTitle: String {
        switch self {
        case .timeline:
            String(localized: "today.timeline.title")
        case .phases:
            String(localized: "today.phases.title")
        case .metrics:
            String(localized: "today.coaching.title")
        case .quickStats:
            String(localized: "today.quickStats")
        case .recentEntries:
            String(localized: "today.recentEntries")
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
        }
    }
}

enum WorkoutKind: String, Codable, CaseIterable, Identifiable {
    case strength
    case cardio
    case hiit
    case mobility
    case cycling
    case yoga
    case other

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .strength:
            String(localized: "workout.kind.strength")
        case .cardio:
            String(localized: "workout.kind.cardio")
        case .hiit:
            String(localized: "workout.kind.hiit")
        case .mobility:
            String(localized: "workout.kind.mobility")
        case .cycling:
            String(localized: "workout.kind.cycling")
        case .yoga:
            String(localized: "workout.kind.yoga")
        case .other:
            String(localized: "workout.kind.other")
        }
    }

    var symbolName: String {
        switch self {
        case .strength:
            "dumbbell.fill"
        case .cardio:
            "figure.run"
        case .hiit:
            "flame.fill"
        case .mobility:
            "figure.walk"
        case .cycling:
            "bicycle"
        case .yoga:
            "figure.yoga"
        case .other:
            "ellipsis.circle.fill"
        }
    }
}

enum WorkoutPerformanceFeeling: String, Codable, CaseIterable, Identifiable {
    case betterThanExpected = "better_than_expected"
    case normal
    case harderThanExpected = "harder_than_expected"

    var id: String { rawValue }

    var localizedName: String {
        switch self {
        case .betterThanExpected:
            String(localized: "workout.feeling.better")
        case .normal:
            String(localized: "workout.feeling.normal")
        case .harderThanExpected:
            String(localized: "workout.feeling.harder")
        }
    }
}

enum WorkoutSource: String, Codable, CaseIterable, Identifiable {
    case manual
    case healthKit = "healthkit"

    var id: String { rawValue }
}

enum WeightSource: String, Codable, CaseIterable, Identifiable {
    case manual
    case healthKit = "healthkit"

    var id: String { rawValue }
}
