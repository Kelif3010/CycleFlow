import Foundation
import SwiftData

@Model
final class WorkoutEntry {
    var id: UUID = UUID()
    var date: Date = Date()
    var workoutKindRaw: String = WorkoutKind.other.rawValue
    var workoutType: String = ""
    var durationSeconds: Double = 0
    var activeEnergyKcal: Double? = nil
    var avgHeartRate: Double? = nil
    var cycleDay: Int = 0
    var phaseRaw: String = CyclePhase.follicular.rawValue
    var perceivedExertion: Int? = nil
    var performanceFeelingRaw: String? = nil
    var exerciseName: String? = nil
    var weightKg: Double? = nil
    var repetitions: Int? = nil
    var isPersonalRecord: Bool = false
    var notes: String? = nil
    var sourceRaw: String = WorkoutSource.manual.rawValue
    var healthKitUUID: String? = nil
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        workoutKindRaw: String = WorkoutKind.other.rawValue,
        workoutType: String = "",
        durationSeconds: Double = 0,
        activeEnergyKcal: Double? = nil,
        avgHeartRate: Double? = nil,
        cycleDay: Int = 0,
        phaseRaw: String = CyclePhase.follicular.rawValue,
        perceivedExertion: Int? = nil,
        performanceFeelingRaw: String? = nil,
        exerciseName: String? = nil,
        weightKg: Double? = nil,
        repetitions: Int? = nil,
        isPersonalRecord: Bool = false,
        notes: String? = nil,
        sourceRaw: String = WorkoutSource.manual.rawValue,
        healthKitUUID: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.date = date
        self.workoutKindRaw = workoutKindRaw
        self.workoutType = workoutType
        self.durationSeconds = durationSeconds
        self.activeEnergyKcal = activeEnergyKcal
        self.avgHeartRate = avgHeartRate
        self.cycleDay = cycleDay
        self.phaseRaw = phaseRaw
        self.perceivedExertion = perceivedExertion
        self.performanceFeelingRaw = performanceFeelingRaw
        self.exerciseName = exerciseName
        self.weightKg = weightKg
        self.repetitions = repetitions
        self.isPersonalRecord = isPersonalRecord
        self.notes = notes
        self.sourceRaw = sourceRaw
        self.healthKitUUID = healthKitUUID
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var phase: CyclePhase {
        get { CyclePhase(rawValue: phaseRaw) ?? .follicular }
        set { phaseRaw = newValue.rawValue }
    }

    var workoutKind: WorkoutKind {
        get { WorkoutKind(rawValue: workoutKindRaw) ?? .other }
        set { workoutKindRaw = newValue.rawValue }
    }

    var performanceFeeling: WorkoutPerformanceFeeling? {
        get { performanceFeelingRaw.flatMap(WorkoutPerformanceFeeling.init(rawValue:)) }
        set { performanceFeelingRaw = newValue?.rawValue }
    }

    var source: WorkoutSource {
        get { WorkoutSource(rawValue: sourceRaw) ?? .manual }
        set { sourceRaw = newValue.rawValue }
    }
}
