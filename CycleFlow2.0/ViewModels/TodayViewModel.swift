import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class TodayViewModel {
    private let calculator = CycleCalculator()
    private let coachingService = TodayCoachingService()
    private let readinessService = TodayReadinessService()
    private let nutritionService = TodayNutritionService()

    var currentPhase: CyclePhase = .follicular
    var cycleDay: Int = 1
    var cycleLength: Int = 29
    var periodDuration: Int = 5
    var daysUntilPeriod: Int = 0
    var daysUntilOvulation: Int = 0
    var confidenceLevel: ConfidenceLevel = .low
    var recentEntries: [CycleEntry] = []
    var currentSettings: CycleSettings?
    var trainingGuidance: TodayTrainingGuidance = TodayCoachingService().guidance(for: .follicular, confidence: .low)
    var readinessState: TodayReadinessState = TodayReadinessService().readiness(for: .follicular, snapshot: nil)
    var nutritionGuidance: TodayNutritionGuidance = TodayNutritionService().guidance(for: .follicular)
    var recoverySnapshot: HealthKitManager.RecoverySnapshot?

    func update(settings: CycleSettings, records: [CycleRecord], entries: [CycleEntry]) {
        updateCore(settings: settings, records: records, entries: entries)
        readinessState = readinessService.readiness(for: currentPhase, snapshot: recoverySnapshot)
    }

    func update(
        settings: CycleSettings,
        records: [CycleRecord],
        entries: [CycleEntry],
        healthKitManager: HealthKitManager
    ) async {
        updateCore(settings: settings, records: records, entries: entries)

        if settings.healthKitSyncEnabled {
            recoverySnapshot = await healthKitManager.fetchRecoverySnapshot(
                settings: settings,
                records: records
            )
        } else {
            recoverySnapshot = nil
        }

        readinessState = readinessService.readiness(
            for: currentPhase,
            snapshot: recoverySnapshot
        )
    }

    private func updateCore(settings: CycleSettings, records: [CycleRecord], entries: [CycleEntry]) {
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
        trainingGuidance = coachingService.guidance(for: currentPhase, confidence: confidenceLevel)
        nutritionGuidance = nutritionService.guidance(for: currentPhase)
        recentEntries = Array(entries.prefix(3))
    }

    func makeDraft() -> PeriodLogDraft {
        PeriodLogDraft(date: Date(), flow: .medium, symptoms: [], mood: nil, energyLevel: 3, notes: "")
    }

    func makeWorkoutDraft() -> WorkoutLogDraft {
        WorkoutLogDraft()
    }

    func makeWeightDraft() -> WeightLogDraft {
        WeightLogDraft()
    }

    func save(
        draft: PeriodLogDraft,
        modelContext: ModelContext,
        settings: CycleSettings,
        records: [CycleRecord],
        healthKitManager: HealthKitManager
    ) async {
        let entry = CycleEntry(date: Calendar.current.startOfDay(for: draft.date))
        entry.flow = draft.flow
        entry.symptoms = Array(draft.symptoms).sorted { $0.localizedName < $1.localizedName }
        entry.mood = draft.mood
        entry.energyLevel = draft.energyLevel
        entry.notes = draft.notes.isEmpty ? nil : draft.notes
        entry.updatedAt = Date()

        modelContext.insert(entry)
        reconcileRecordState(for: entry, settings: settings, records: records, modelContext: modelContext)
        try? modelContext.save()

        await healthKitManager.writeMenstrualFlowIfNeeded(entry: entry, enabled: settings.healthKitSyncEnabled)
    }

    func saveWorkout(
        draft: WorkoutLogDraft,
        modelContext: ModelContext,
        settings: CycleSettings,
        records: [CycleRecord]
    ) async {
        let workoutDate = Calendar.current.startOfDay(for: draft.date)
        let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
        let cycleDay = calculator.cycleDay(
            from: settings.lastPeriodStartDate,
            cycleLength: cycleLength,
            referenceDate: workoutDate
        )
        let phase = calculator.phase(
            cycleDay: cycleDay,
            periodDuration: periodDuration,
            cycleLength: cycleLength
        )

        let workoutType = draft.trimmedTitle.isEmpty ? draft.kind.localizedName : draft.trimmedTitle

        let entry = WorkoutEntry(
            date: workoutDate,
            workoutKindRaw: draft.kind.rawValue,
            workoutType: workoutType,
            durationSeconds: Double(draft.durationMinutes * 60),
            activeEnergyKcal: nil,
            avgHeartRate: nil,
            cycleDay: cycleDay,
            phaseRaw: phase.rawValue,
            perceivedExertion: draft.perceivedExertion,
            performanceFeelingRaw: draft.performanceFeeling.rawValue,
            exerciseName: draft.trimmedExerciseName.isEmpty ? nil : draft.trimmedExerciseName,
            weightKg: draft.parsedWeightKg,
            repetitions: draft.parsedRepetitions,
            isPersonalRecord: draft.isPersonalRecord,
            notes: draft.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : draft.notes.trimmingCharacters(in: .whitespacesAndNewlines),
            sourceRaw: WorkoutSource.manual.rawValue,
            healthKitUUID: nil,
            createdAt: Date(),
            updatedAt: Date()
        )

        modelContext.insert(entry)
        try? modelContext.save()
    }

    func saveWeight(
        draft: WeightLogDraft,
        modelContext: ModelContext,
        settings: CycleSettings,
        records: [CycleRecord]
    ) async {
        guard let weightKg = draft.parsedWeightKg else {
            return
        }

        let entryDate = Calendar.current.startOfDay(for: draft.date)
        let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
        let cycleDay = calculator.cycleDay(
            from: settings.lastPeriodStartDate,
            cycleLength: cycleLength,
            referenceDate: entryDate
        )
        let phase = calculator.phase(
            cycleDay: cycleDay,
            periodDuration: periodDuration,
            cycleLength: cycleLength
        )

        let entry = WeightEntry(
            date: entryDate,
            weightKg: weightKg,
            cycleDay: cycleDay,
            phaseRaw: phase.rawValue,
            sourceRaw: WeightSource.manual.rawValue,
            healthKitUUID: nil,
            note: draft.note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : draft.note.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: Date(),
            updatedAt: Date()
        )

        modelContext.insert(entry)
        try? modelContext.save()
    }

    private func reconcileRecordState(
        for entry: CycleEntry,
        settings: CycleSettings,
        records: [CycleRecord],
        modelContext: ModelContext
    ) {
        guard entry.flow != nil else {
            return
        }

        let calendar = Calendar.current
        let normalizedEntryDate = calendar.startOfDay(for: entry.date)
        let normalizedLastStart = calendar.startOfDay(for: settings.lastPeriodStartDate)
        let gapToCurrentStart = calendar.dateComponents(
            [.day],
            from: normalizedLastStart,
            to: normalizedEntryDate
        ).day ?? 0

        let sortedRecords = records.sorted { $0.startDate > $1.startDate }
        let mostRecentRecord = sortedRecords.first

        if gapToCurrentStart >= 21 {
            if let mostRecentRecord {
                mostRecentRecord.calculatedLength = gapToCurrentStart
            }

            settings.lastPeriodStartDate = normalizedEntryDate
            modelContext.insert(
                CycleRecord(
                    startDate: normalizedEntryDate,
                    endDate: normalizedEntryDate,
                    calculatedLength: nil,
                    periodDuration: 1,
                    source: "manual"
                )
            )
            return
        }

        guard let mostRecentRecord else {
            settings.lastPeriodStartDate = normalizedEntryDate
            modelContext.insert(
                CycleRecord(
                    startDate: normalizedEntryDate,
                    endDate: normalizedEntryDate,
                    calculatedLength: nil,
                    periodDuration: 1,
                    source: "manual"
                )
            )
            return
        }

        if normalizedEntryDate < mostRecentRecord.startDate {
            mostRecentRecord.startDate = normalizedEntryDate
            settings.lastPeriodStartDate = normalizedEntryDate
        }

        mostRecentRecord.endDate = max(mostRecentRecord.endDate ?? normalizedEntryDate, normalizedEntryDate)

        let actualDays = (calendar.dateComponents([.day], from: mostRecentRecord.startDate, to: mostRecentRecord.endDate ?? normalizedEntryDate).day ?? 0) + 1
        mostRecentRecord.periodDuration = max(1, actualDays)
    }
}
