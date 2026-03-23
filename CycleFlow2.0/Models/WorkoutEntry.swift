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
    
    // CLA-Core Erweiterungen
    var rpe: Int? = nil                 // 1–10 (Rate of Perceived Exertion)
    var isPR: Bool = false              // Personal Record Flag
    var prValue: Double? = nil          // Wert des PRs
    var prUnit: String? = nil           // Einheit des PRs
    var notes: String? = nil
    var feelRaw: String? = nil          // "strong" | "weak" | "normal"
    var decisionFeedbackRaw: String? = nil // "too_easy" | "just_right" | "too_hard"

    var decisionFeedback: DecisionFeedbackKind? {
        get { decisionFeedbackRaw.flatMap(DecisionFeedbackKind.init(rawValue:)) }
        set { decisionFeedbackRaw = newValue?.rawValue }
    }

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        workoutType: String = "",
        durationSeconds: Double = 0,
        activeEnergyKcal: Double? = nil,
        avgHeartRate: Double? = nil,
        cycleDay: Int = 0,
        phaseRaw: String = CyclePhase.follicular.rawValue,
        healthKitUUID: String? = nil,
        rpe: Int? = nil,
        isPR: Bool = false,
        prValue: Double? = nil,
        prUnit: String? = nil,
        notes: String? = nil,
        feelRaw: String? = nil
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
        self.rpe = rpe
        self.isPR = isPR
        self.prValue = prValue
        self.prUnit = prUnit
        self.notes = notes
        self.feelRaw = feelRaw
    }

    var phase: CyclePhase {
        get { CyclePhase(rawValue: phaseRaw) ?? .follicular }
        set { phaseRaw = newValue.rawValue }
    }
}
