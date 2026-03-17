import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class TodayViewModel {
    private let calculator = CycleCalculator()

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
