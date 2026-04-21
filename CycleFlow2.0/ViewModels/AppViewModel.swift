import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class AppViewModel {
    enum Tab: Int, Hashable, CaseIterable {
        case today
        case calendar
        case add
        case insights
        case knowledge

        var title: String {
            switch self {
            case .today: return String(localized: "tab.today")
            case .calendar: return String(localized: "tab.calendar")
            case .add: return ""
            case .insights: return String(localized: "tab.insights")
            case .knowledge: return String(localized: "tab.knowledge")
            }
        }

        var symbolName: String {
            switch self {
            case .today: return "sparkles.rectangle.stack"
            case .calendar: return "calendar"
            case .add: return "plus.circle"
            case .insights: return "chart.xyaxis.line"
            case .knowledge: return "book.closed"
            }
        }
    }

    var selectedTab: Tab = .today
    var isPresentingPeriodSheet = false

    private let calendar = Calendar.current

    func bootstrapIfNeeded(
        settings existingSettings: [CycleSettings],
        records existingRecords: [CycleRecord],
        modelContext: ModelContext,
        runtime: SimulatorSeedRuntime = .current
    ) {
        PredictionDebug.measure("AppViewModel.bootstrapIfNeeded") {
            let activeSettings = CycleSettings.active(in: existingSettings) ?? {
                let settings = CycleSettings()
                modelContext.insert(settings)
                PredictionDebug.event(
                    "bootstrap.settings.created",
                    metadata: [:],
                    logger: PredictionLog.lifecycle,
                    level: .info
                )
                return settings
            }()

            let didNormalizeSettings = normalizeSettings(
                activeSettings: activeSettings,
                allSettings: existingSettings,
                modelContext: modelContext
            )
            let didInstallSimulatorSeed = SimulatorSeedDataInstaller(runtime: runtime).installIfNeeded(
                settings: activeSettings,
                records: existingRecords,
                modelContext: modelContext
            )
            let recordsForNormalization = didInstallSimulatorSeed
                ? ((try? modelContext.fetch(
                    FetchDescriptor<CycleRecord>(
                        sortBy: [SortDescriptor(\.startDate, order: .reverse)]
                    )
                )) ?? existingRecords)
                : existingRecords
            let didNormalizeSeedRecords = ensureSeedRecord(
                settings: activeSettings,
                records: recordsForNormalization,
                modelContext: modelContext
            )

            PredictionDebug.event(
                "bootstrap.completed",
                metadata: [
                    "normalizedSettings": didNormalizeSettings ? "1" : "0",
                    "installedSeed": didInstallSimulatorSeed ? "1" : "0",
                    "normalizedSeed": didNormalizeSeedRecords ? "1" : "0",
                    "settingsCount": "\(existingSettings.count)",
                    "recordCount": "\(existingRecords.count)",
                ],
                logger: PredictionLog.lifecycle
            )

            if didNormalizeSettings || didInstallSimulatorSeed || didNormalizeSeedRecords {
                try? modelContext.save()
            }
        }
    }

    func completeOnboarding(
        settings: CycleSettings,
        records: [CycleRecord],
        cycleLength: Int,
        periodDuration: Int,
        lastPeriodStartDate: Date,
        healthSyncEnabled: Bool,
        trainingGoal: TrainingGoal = .generalFitness,
        modelContext: ModelContext
    ) {
        settings.calculationMode = .automatic
        settings.manualCycleLength = cycleLength
        settings.manualPeriodDuration = periodDuration
        settings.lastPeriodStartDate = Calendar.current.startOfDay(for: lastPeriodStartDate)
        settings.healthKitSyncEnabled = healthSyncEnabled
        settings.trainingGoal = trainingGoal
        settings.onboardingCompleted = true
        AnalyticsService.shared.trackOnboardingCompleted()
        selectedTab = .today
        isPresentingPeriodSheet = true

        ensureSeedRecord(settings: settings, records: records, modelContext: modelContext)
        try? modelContext.save()
    }

    @discardableResult
    private func ensureSeedRecord(
        settings: CycleSettings,
        records: [CycleRecord],
        modelContext: ModelContext
    ) -> Bool {
        let seedRecords = records.filter(\.isSeed)
        let observedRecords = records.filter { $0.isSeed == false }

        if observedRecords.isEmpty == false {
            guard seedRecords.isEmpty == false else {
                return false
            }

            for seedRecord in seedRecords {
                modelContext.delete(seedRecord)
            }

            return true
        }

        let startDate = calendar.startOfDay(for: settings.lastPeriodStartDate)
        let expectedDuration = settings.manualPeriodDuration ?? 5
        let expectedEndDate = calendar.date(
            byAdding: .day,
            value: expectedDuration - 1,
            to: startDate
        ) ?? startDate
        let primarySeedRecord = seedRecords.max { lhs, rhs in
            if lhs.startDate != rhs.startDate {
                return lhs.startDate < rhs.startDate
            }

            return lhs.id.uuidString < rhs.id.uuidString
        }

        guard let primarySeedRecord else {
            modelContext.insert(
                CycleRecord(
                    startDate: startDate,
                    endDate: expectedEndDate,
                    periodDuration: expectedDuration,
                    source: "seed"
                )
            )
            return true
        }

        var didChange = false

        if calendar.startOfDay(for: primarySeedRecord.startDate) != startDate {
            primarySeedRecord.startDate = startDate
            didChange = true
        }

        if primarySeedRecord.periodDuration != expectedDuration {
            primarySeedRecord.periodDuration = expectedDuration
            didChange = true
        }

        if calendar.startOfDay(for: primarySeedRecord.endDate ?? primarySeedRecord.startDate) != expectedEndDate {
            primarySeedRecord.endDate = expectedEndDate
            didChange = true
        }

        for duplicateSeed in seedRecords where duplicateSeed.id != primarySeedRecord.id {
            modelContext.delete(duplicateSeed)
            didChange = true
        }

        return didChange
    }

    @discardableResult
    private func normalizeSettings(
        activeSettings: CycleSettings,
        allSettings: [CycleSettings],
        modelContext: ModelContext
    ) -> Bool {
        let normalizedAnchor = calendar.startOfDay(for: activeSettings.lastPeriodStartDate)
        var didChange = false

        if activeSettings.lastPeriodStartDate != normalizedAnchor {
            activeSettings.lastPeriodStartDate = normalizedAnchor
            didChange = true
        }

        guard allSettings.count > 1 else {
            return didChange
        }

        for duplicateSettings in allSettings where duplicateSettings.id != activeSettings.id {
            modelContext.delete(duplicateSettings)
            didChange = true
        }

        return didChange
    }
}
