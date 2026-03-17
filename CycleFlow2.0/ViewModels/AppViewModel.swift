import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class AppViewModel {
    enum Tab: Int, Hashable, CaseIterable {
        case today
        case calendar
        case insights
        case settings

        var title: String {
            switch self {
            case .today: return String(localized: "tab.today")
            case .calendar: return String(localized: "tab.calendar")
            case .insights: return String(localized: "tab.insights")
            case .settings: return String(localized: "tab.settings")
            }
        }

        var symbolName: String {
            switch self {
            case .today: return "sparkles.rectangle.stack"
            case .calendar: return "calendar"
            case .insights: return "chart.xyaxis.line"
            case .settings: return "slider.horizontal.3"
            }
        }
    }

    var selectedTab: Tab = .today
    var isPresentingPeriodSheet = false
    var isPresentingWorkoutSheet = false
    var isPresentingWeightSheet = false

    func bootstrapIfNeeded(
        settings existingSettings: [CycleSettings],
        records existingRecords: [CycleRecord],
        modelContext: ModelContext
    ) {
        guard existingSettings.isEmpty else {
            if let settings = existingSettings.first, settings.onboardingCompleted {
                ensureSeedRecord(settings: settings, records: existingRecords, modelContext: modelContext)
            }
            return
        }

        let settings = CycleSettings()
        modelContext.insert(settings)
        try? modelContext.save()
    }

    func completeOnboarding(
        settings: CycleSettings,
        records: [CycleRecord],
        cycleLength: Int,
        periodDuration: Int,
        lastPeriodStartDate: Date,
        healthSyncEnabled: Bool,
        modelContext: ModelContext
    ) {
        settings.calculationMode = .automatic
        settings.manualCycleLength = cycleLength
        settings.manualPeriodDuration = periodDuration
        settings.lastPeriodStartDate = Calendar.current.startOfDay(for: lastPeriodStartDate)
        settings.healthKitSyncEnabled = healthSyncEnabled
        settings.onboardingCompleted = true

        ensureSeedRecord(settings: settings, records: records, modelContext: modelContext)
        try? modelContext.save()
    }

    private func ensureSeedRecord(
        settings: CycleSettings,
        records: [CycleRecord],
        modelContext: ModelContext
    ) {
        guard records.isEmpty else {
            if let seedRecord = records.first(where: { $0.source == "seed" }) {
                seedRecord.startDate = Calendar.current.startOfDay(for: settings.lastPeriodStartDate)
                seedRecord.periodDuration = settings.manualPeriodDuration ?? 5
                seedRecord.endDate = Calendar.current.date(
                    byAdding: .day,
                    value: (settings.manualPeriodDuration ?? 5) - 1,
                    to: seedRecord.startDate
                )
                try? modelContext.save()
            }
            return
        }

        let startDate = Calendar.current.startOfDay(for: settings.lastPeriodStartDate)
        modelContext.insert(
            CycleRecord(
                startDate: startDate,
                endDate: Calendar.current.date(
                    byAdding: .day,
                    value: (settings.manualPeriodDuration ?? 5) - 1,
                    to: startDate
                ),
                periodDuration: settings.manualPeriodDuration ?? 5,
                source: "seed"
            )
        )
    }
}
