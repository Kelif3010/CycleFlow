import BackgroundTasks
import SwiftData
import WidgetKit

enum BackgroundRefreshHandler {
    static let taskIdentifier = "com.cycleflow.morning-refresh"

    /// Submit a BGAppRefreshTaskRequest scheduled for ~6am next day.
    /// Call this once at launch and again at the start of each background execution.
    static func scheduleNextMorningRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: taskIdentifier)
        var components = DateComponents()
        components.hour = 6
        components.minute = 0
        let nextRun = Calendar.current.nextDate(
            after: .now,
            matching: components,
            matchingPolicy: .nextTime
        ) ?? Date().addingTimeInterval(8 * 3600)
        request.earliestBeginDate = nextRun
        try? BGTaskScheduler.shared.submit(request)
    }

    /// Entry point called by BGTaskScheduler when the task fires.
    static func handleMorningRefresh(task: BGAppRefreshTask) {
        // Re-schedule immediately so the chain continues
        scheduleNextMorningRefresh()

        let work = Task {
            do {
                try await performMorningRefresh()
                task.setTaskCompleted(success: true)
            } catch {
                PredictionDebug.event(
                    "background.morningRefresh.failed",
                    metadata: ["error": error.localizedDescription],
                    logger: PredictionLog.lifecycle,
                    level: .error
                )
                task.setTaskCompleted(success: false)
            }
        }

        task.expirationHandler = {
            work.cancel()
        }
    }

    // MARK: - Private

    private static func performMorningRefresh() async throws {
        let container = AppModelContainer.make()
        let context = ModelContext(container)
        let healthKitManager = HealthKitManager()

        guard let settings = try context.fetch(FetchDescriptor<CycleSettings>()).first else {
            return
        }
        let records = try context.fetch(FetchDescriptor<CycleRecord>())

        if settings.healthKitSyncEnabled {
            let existingDailyHealthContexts = try context.fetch(FetchDescriptor<DailyHealthContext>())
            _ = await healthKitManager.importDailyHealthContexts(
                modelContext: context,
                settings: settings,
                records: records,
                existingContexts: existingDailyHealthContexts
            )
        }

        let calculator = CycleCalculator()
        let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
        let cycleDay = calculator.cycleDay(
            from: settings.lastPeriodStartDate,
            cycleLength: cycleLength
        )
        let phase = calculator.phase(
            cycleDay: cycleDay,
            periodDuration: periodDuration,
            cycleLength: cycleLength
        )

        WidgetDataManager.shared.updateWidgetData(
            phase: phase,
            cycleDay: cycleDay,
            trainingFocus: phase.localizedName
        )
        WidgetCenter.shared.reloadAllTimelines()

        PredictionDebug.event(
            "background.morningRefresh.completed",
            metadata: [
                "phase": phase.rawValue,
                "cycleDay": "\(cycleDay)",
            ],
            logger: PredictionLog.lifecycle
        )
    }
}
