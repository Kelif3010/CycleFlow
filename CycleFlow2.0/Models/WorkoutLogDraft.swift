import Foundation

struct WorkoutLogDraft {
    var date: Date = Date()
    var kind: WorkoutKind = .strength
    var title: String = ""
    var durationMinutes: Int = 45
    var perceivedExertion: Int = 7
    var performanceFeeling: WorkoutPerformanceFeeling = .normal
    var exerciseName: String = ""
    var weightText: String = ""
    var repetitionsText: String = ""
    var isPersonalRecord = false
    var notes: String = ""

    var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var trimmedExerciseName: String {
        exerciseName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var parsedWeightKg: Double? {
        let normalized = weightText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")

        guard normalized.isEmpty == false else {
            return nil
        }

        return Double(normalized)
    }

    var parsedRepetitions: Int? {
        let normalized = repetitionsText.trimmingCharacters(in: .whitespacesAndNewlines)

        guard normalized.isEmpty == false else {
            return nil
        }

        return Int(normalized)
    }
}
