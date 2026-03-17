import Foundation
import SwiftData

@Model
final class WorkoutEntry {
    var id: UUID = UUID()
    var date: Date = Date()
    var workoutType: String = ""
    var durationSeconds: Double = 0
    var activeEnergyKcal: Double? = nil
    var avgHeartRate: Double? = nil
    var cycleDay: Int = 0
    var phaseRaw: String = CyclePhase.follicular.rawValue
    var healthKitUUID: String? = nil

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        workoutType: String = "",
        durationSeconds: Double = 0,
        activeEnergyKcal: Double? = nil,
        avgHeartRate: Double? = nil,
        cycleDay: Int = 0,
        phaseRaw: String = CyclePhase.follicular.rawValue,
        healthKitUUID: String? = nil
    ) {
        self.id = id
        self.date = date
        self.workoutType = workoutType
        self.durationSeconds = durationSeconds
        self.activeEnergyKcal = activeEnergyKcal
        self.avgHeartRate = avgHeartRate
        self.cycleDay = cycleDay
        self.phaseRaw = phaseRaw
        self.healthKitUUID = healthKitUUID
    }

    var phase: CyclePhase {
        get { CyclePhase(rawValue: phaseRaw) ?? .follicular }
        set { phaseRaw = newValue.rawValue }
    }
}
