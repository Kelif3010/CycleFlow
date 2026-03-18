import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class TodayViewModel {
    private let calculator = CycleCalculator()
    private let periodTrackingReconciler = PeriodTrackingReconciler()

    var currentPhase: CyclePhase = .follicular
    var cycleDay: Int = 1
    var cycleLength: Int = 29
    var periodDuration: Int = 5
    var daysUntilPeriod: Int = 0
    var daysUntilOvulation: Int = 0
    var confidenceLevel: ConfidenceLevel = .low
    var recentEntries: [CycleEntry] = []
    var currentSettings: CycleSettings?

    func update(settings: CycleSettings, records: [CycleRecord], entries: [CycleEntry]) {
        currentSettings = settings
        cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
        cycleDay = calculator.cycleDay(from: settings.lastPeriodStartDate, cycleLength: cycleLength)
        currentPhase = calculator.phase(
            cycleDay: cycleDay,
            periodDuration: periodDuration,
            cycleLength: cycleLength
        )
        daysUntilPeriod = calculator.daysUntilNextPeriod(
            currentCycleDay: cycleDay,
            cycleLength: cycleLength
        )
        daysUntilOvulation = calculator.daysUntilOvulation(
            currentCycleDay: cycleDay,
            cycleLength: cycleLength
        )
        confidenceLevel = calculator.confidence(from: records)
        recentEntries = Array(entries.prefix(3))
    }

    func makeDraft() -> PeriodLogDraft {
        PeriodLogDraft(date: Date(), flow: .medium, symptoms: [], mood: nil, energyLevel: 3, notes: "")
    }

    func save(
        draft: PeriodLogDraft,
        modelContext: ModelContext,
        settings: CycleSettings,
        records: [CycleRecord],
        healthKitManager: HealthKitManager
    ) async {
        let entry: CycleEntry

        do {
            entry = try periodTrackingReconciler.upsertEntry(
                on: draft.date,
                modelContext: modelContext
            ) { entry in
                entry.flow = draft.flow
                entry.symptoms = Array(draft.symptoms).sorted { $0.localizedName < $1.localizedName }
                entry.mood = draft.mood
                entry.energyLevel = draft.energyLevel
                entry.notes = draft.notes.isEmpty ? nil : draft.notes
            }
        } catch {
            return
        }

        periodTrackingReconciler.reconcileManualRecordState(
            for: entry,
            settings: settings,
            records: records,
            modelContext: modelContext
        )
        try? modelContext.save()

        await healthKitManager.writeMenstrualFlowIfNeeded(entry: entry, enabled: settings.healthKitSyncEnabled)
    }
}
