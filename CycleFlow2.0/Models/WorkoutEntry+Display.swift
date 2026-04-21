import Foundation

extension WorkoutEntry {

    /// Anzeigename auf Deutsch: HealthKit-Namen übersetzt, manuell geloggte über WorkoutType-Lokalisierung.
    @MainActor var displayName: String {
        // Manuell geloggte Typen → lokalisierter Name aus WorkoutType Enum
        if let type = WorkoutType(rawValue: workoutType) {
            return type.localizedName
        }
        // HealthKit-Namen (auf Englisch gespeichert) → deutsche Übersetzung
        return Self.healthKitNameDE[workoutType] ?? (workoutType.isEmpty ? WorkoutType.other.localizedName : workoutType)
    }

    /// Übersetzungstabelle HealthKit Englisch → Deutsch
    private static let healthKitNameDE: [String: String] = [
        "Running":              "Laufen",
        "Walking":              "Spazieren",
        "Hiking":               "Wandern",
        "Cycling":              "Radfahren",
        "Swimming":             "Schwimmen",
        "Strength Training":    "Krafttraining",
        "Functional Strength":  "Funktionelles Training",
        "HIIT":                 "HIIT",
        "Mixed Cardio":         "Cardio Mix",
        "Elliptical":           "Crosstrainer",
        "Rowing":               "Rudern",
        "Stair Climbing":       "Treppensteigen",
        "Yoga":                 "Yoga",
        "Pilates":              "Pilates",
        "Dance":                "Tanzen",
        "Core Training":        "Core-Training",
        "Flexibility":          "Dehnübungen",
        "Cooldown":             "Cooldown",
        "Other":                "Andere",
        "Indoor Cycling":       "Indoor-Radfahren",
        "Outdoor Cycling":      "Outdoor-Radfahren",
        "Indoor Running":       "Laufband",
        "Outdoor Running":      "Laufen",
        "Outdoor Walk":         "Spazieren",
        "Indoor Walk":          "Indoor-Spazieren",
        "Open Water Swimming":  "Freiwasser-Schwimmen",
        "Pool Swimming":        "Schwimmen",
        "Cross Training":       "Cross-Training",
        "Functional Training":  "Funktionelles Training",
        "Boxing":               "Boxen",
        "Martial Arts":         "Kampfsport",
        "Gymnastics":           "Turnen",
        "Jump Rope":            "Seilspringen",
    ]

    /// SF Symbol passend zum Workout-Typ (Apple Fitness / HealthKit Icons).
    var sfSymbol: String {
        switch workoutType {
        // HealthKit display names (gespeichert via HKWorkoutActivityType.displayName)
        case "Running":             return "figure.run"
        case "Walking":             return "figure.walk"
        case "Hiking":              return "figure.hiking"
        case "Cycling":             return "figure.outdoor.cycle"
        case "Swimming":            return "figure.pool.swim"
        case "Strength Training":   return "figure.strengthtraining.traditional"
        case "Functional Strength": return "figure.strengthtraining.functional"
        case "HIIT":                return "figure.highintensity.intervaltraining"
        case "Mixed Cardio":        return "figure.mixed.cardio"
        case "Elliptical":          return "figure.elliptical"
        case "Rowing":              return "figure.rowing"
        case "Stair Climbing":      return "figure.stair.stepper"
        case "Yoga":                return "figure.yoga"
        case "Pilates":             return "figure.pilates"
        case "Dance":               return "figure.dance"
        case "Core Training":       return "figure.core.training"
        case "Flexibility":         return "figure.flexibility"
        case "Cooldown":            return "figure.cooldown"
        // WorkoutType raw values (manuell geloggt)
        case "strength":            return "figure.strengthtraining.traditional"
        case "cardio":              return "figure.run"
        case "mobility":            return "figure.flexibility"
        case "cycling":             return "figure.outdoor.cycle"
        case "hiit":                return "figure.highintensity.intervaltraining"
        default:                    return "figure.mixed.cardio"
        }
    }
}
