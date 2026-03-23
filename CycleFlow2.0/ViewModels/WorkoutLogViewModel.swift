import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class WorkoutLogViewModel {
    private enum SaveError: LocalizedError {
        case persistenceFailed

        var errorDescription: String? {
            String(
                localized: "workout.log.save.failed",
                defaultValue: "Training konnte nicht gespeichert werden. Bitte versuche es erneut."
            )
        }
    }

    private let calculator = CycleCalculator()
    
    var date: Date = Date()
    var selectedType: WorkoutType = .strength
    var durationMinutes: Int = 45
    var rpe: Int = 5
    var feel: WorkoutFeel = .normal
    var isPR: Bool = false
    var prValue: Double? = nil
    var prUnit: String = "kg"
    var notes: String = ""
    
    func applyLastWorkout(from workouts: [WorkoutEntry]) {
        guard let last = workouts.sorted(by: { $0.date > $1.date }).first else { return }
        if let type = WorkoutType(rawValue: last.workoutType) {
            selectedType = type
        }
        durationMinutes = max(5, Int(last.durationSeconds / 60))
        if let lastRPE = last.rpe {
            rpe = lastRPE
        }
    }

    func save(modelContext: ModelContext, settings: CycleSettings, records: [CycleRecord]) throws {
        let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
        
        let cycleDay = calculator.cycleDay(
            from: settings.lastPeriodStartDate,
            cycleLength: cycleLength,
            referenceDate: date
        )
        
        let phase = calculator.phase(
            cycleDay: cycleDay,
            periodDuration: periodDuration,
            cycleLength: cycleLength
        )
        
        let entry = WorkoutEntry(
            date: date,
            workoutType: selectedType.rawValue,
            durationSeconds: Double(durationMinutes * 60),
            cycleDay: cycleDay,
            phaseRaw: phase.rawValue,
            rpe: rpe,
            isPR: isPR,
            prValue: isPR ? prValue : nil,
            prUnit: isPR ? prUnit : nil,
            notes: notes.isEmpty ? nil : notes,
            feelRaw: feel.rawValue
        )
        
        modelContext.insert(entry)
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw SaveError.persistenceFailed
        }
        AnalyticsService.shared.trackFirstWorkoutLogged()
        Task { await NotificationManager.shared.scheduleTodayFeedbackNotification() }
    }
}

