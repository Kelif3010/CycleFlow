import Foundation
import HealthKit
import Observation
import SwiftData
import WidgetKit

@MainActor
@Observable
final class HealthKitManager {
    enum AuthorizationState {
        case unknown
        case unavailable
        case authorized
        case denied
    }

    struct ImportCandidate: Identifiable {
        let id = UUID()
        let date: Date
        let flow: FlowIntensity?
        let details: [String]
    }

    struct ImportPreview: Identifiable {
        let id = UUID()
        let candidates: [ImportCandidate]
        let earliestDate: Date?
        let latestDate: Date?
        let suggestedLastPeriodStart: Date?

        var importableCount: Int {
            candidates.count
        }
    }

    struct RecoverySnapshot {
        let averageSleepHours: Double?
        let restingHeartRate: Double?
        let heartRateVariability: Double?
        let temperatureDeltaCelsius: Double?
        let isLutealTemperatureConfirmed: Bool
        /// 30-day median — nil when fewer than 7 samples available
        let baselineHRV: Double?
        /// 30-day median — nil when fewer than 7 samples available
        let baselineRHR: Double?
    }

    struct DailyHealthSyncStatus {
        enum State {
            case hidden
            case synchronizing
            case synchronized
            case failed
        }

        let state: State
        let title: String
        let detail: String?
        let completedSteps: Int
        let totalSteps: Int

        static let hidden = DailyHealthSyncStatus(
            state: .hidden,
            title: "",
            detail: nil,
            completedSteps: 0,
            totalSteps: 0
        )

        var progressValue: Double {
            guard totalSteps > 0 else {
                return 0
            }
            return min(max(Double(completedSteps) / Double(totalSteps), 0), 1)
        }

        var progressPercent: Int {
            Int((progressValue * 100).rounded())
        }

        var isVisible: Bool {
            state != .hidden
        }

        var isSuccessful: Bool {
            state == .synchronized
        }
    }

    private let store = HKHealthStore()
    private let menstrualFlowType = HKObjectType.categoryType(forIdentifier: .menstrualFlow)
    private let intermenstrualBleedingType = HKObjectType.categoryType(forIdentifier: .intermenstrualBleeding)
    private let cervicalMucusType = HKObjectType.categoryType(forIdentifier: .cervicalMucusQuality)
    private let sleepAnalysisType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)
    private let wristTemperatureType = HKQuantityType.quantityType(forIdentifier: .appleSleepingWristTemperature)
    private let bodyTemperatureType = HKQuantityType.quantityType(forIdentifier: .bodyTemperature)
    private let breathingRateType = HKQuantityType.quantityType(forIdentifier: .respiratoryRate)
    private let restingHeartRateType = HKQuantityType.quantityType(forIdentifier: .restingHeartRate)
    private let heartRateVariabilityType = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN)
    private let heartRateType = HKQuantityType.quantityType(forIdentifier: .heartRate)
    private let stepCountType = HKQuantityType.quantityType(forIdentifier: .stepCount)
    private let walkingRunningDistanceType = HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning)
    private let activeEnergyType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)
    private let bodyMassType = HKQuantityType.quantityType(forIdentifier: .bodyMass)
    private let estimatedWorkoutEffortScoreType = HKQuantityType.quantityType(forIdentifier: .estimatedWorkoutEffortScore)
    private let workoutEffortScoreType = HKQuantityType.quantityType(forIdentifier: .workoutEffortScore)
    private let workoutType = HKObjectType.workoutType()

    /// Lightweight value passed to the enrichment sheet when a new HK workout is detected.
    struct PendingWorkoutEnrichment: Identifiable {
        let id: UUID            // HK workout UUID
        let workoutType: String
        let durationSeconds: Double
        let activeEnergyKcal: Double?
        let suggestedRPE: Int?  // from HK workoutEffortScore (iOS 17+), nil if unavailable
        let date: Date
    }

    var authorizationState: AuthorizationState = .unknown
    private var workoutObserverQuery: HKObserverQuery?
    private var healthDataObserverQueries: [HKObserverQuery] = []
    var pendingWorkoutEnrichment: PendingWorkoutEnrichment? = nil
    var dailyHealthSyncStatus: DailyHealthSyncStatus = .hidden
    private let lastKnownWorkoutDateKey = "cycleflow.lastKnownWorkoutDate"
    private let lastDailyHealthSyncDateKey = "cycleflow.lastDailyHealthSyncDate"
    private let lastWorkoutSyncDateKey = "cycleflow.lastWorkoutSyncDate"
    private var didRequestAuthorizationThisLaunch = false
    /// Prevents concurrent runs of importDailyHealthContexts when multiple HK
    /// observers fire simultaneously at app launch.
    private var isDailySyncRunning = false
    /// Prevents concurrent runs of importWorkouts when workout/effort observers
    /// fire simultaneously.
    private var isWorkoutSyncRunning = false

    var isAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    var canAttemptReadData: Bool {
        guard isAvailable else {
            return false
        }

        switch authorizationState {
        case .authorized, .denied:
            return true
        case .unknown, .unavailable:
            return false
        }
    }

    func refreshAuthorizationState() {
        guard isAvailable, let menstrualFlowType else {
            authorizationState = .unavailable
            return
        }

        switch store.authorizationStatus(for: menstrualFlowType) {
        case .notDetermined:
            authorizationState = .unknown
        case .sharingAuthorized:
            authorizationState = .authorized
        case .sharingDenied:
            authorizationState = .denied
        @unknown default:
            authorizationState = .unknown
        }
    }

    func requestAuthorizationIfNeeded() async {
        await PredictionDebug.measure("HealthKitManager.requestAuthorizationIfNeeded") {
            refreshAuthorizationState()

            guard didRequestAuthorizationThisLaunch == false || authorizationState == .unknown else {
                PredictionDebug.counter("HealthKitManager.requestAuthorizationIfNeeded.skipped")
                return
            }

            guard isAvailable, let menstrualFlowType else {
                authorizationState = .unavailable
                PredictionDebug.event(
                    "healthkit.authorization.unavailable",
                    metadata: [:],
                    logger: PredictionLog.health,
                    level: .notice
                )
                return
            }

            let readTypes = Set<HKObjectType>(
                [
                    menstrualFlowType,
                    intermenstrualBleedingType,
                    cervicalMucusType,
                    sleepAnalysisType,
                    wristTemperatureType,
                    bodyTemperatureType,
                    breathingRateType,
                    restingHeartRateType,
                    heartRateVariabilityType,
                    stepCountType,
                    walkingRunningDistanceType,
                    activeEnergyType,
                    heartRateType,
                    bodyMassType,
                    estimatedWorkoutEffortScoreType,
                    workoutEffortScoreType,
                    workoutType,
                ]
                .compactMap { $0 }
            )
            let writeTypes: Set<HKSampleType> = [menstrualFlowType]

            do {
                try await store.requestAuthorization(toShare: writeTypes, read: readTypes)
                didRequestAuthorizationThisLaunch = true
                refreshAuthorizationState()
                PredictionDebug.event(
                    "healthkit.authorization.requested",
                    metadata: [
                        "state": authorizationStateLabel,
                        "angefragteDatentypen": "\(readTypes.count)",
                        "trainingsAnstrengungAngefragt": workoutEffortScoreType == nil ? "0" : "1",
                    ],
                    logger: PredictionLog.health,
                    level: .info
                )
            } catch {
                didRequestAuthorizationThisLaunch = true
                authorizationState = .denied
                PredictionDebug.event(
                    "healthkit.authorization.failed",
                    metadata: [:],
                    logger: PredictionLog.health,
                    level: .error
                )
            }
        }
    }

    /// Enables HealthKit background delivery and starts an HKObserverQuery for workouts.
    /// Must be called each app launch (foreground and background) so the query is active.
    func startBackgroundObservers() {
        guard isAvailable else { return }

        // Enable background delivery using the async API so errors surface in the log.
        // Persists across launches; safe to call repeatedly.
        let deliveryTypes: [(HKObjectType?, HKUpdateFrequency)] = [
            (workoutType,                        .immediate),
            (sleepAnalysisType,                  .immediate),
            (bodyMassType,                       .hourly),
            (breathingRateType,                  .hourly),
            (restingHeartRateType,               .hourly),
            (heartRateVariabilityType,           .hourly),
            (wristTemperatureType,               .hourly),
            (bodyTemperatureType,                .hourly),
            (stepCountType,                      .hourly),
            (walkingRunningDistanceType,         .hourly),
            (activeEnergyType,                   .hourly),
            (workoutEffortScoreType,             .hourly),
            (estimatedWorkoutEffortScoreType,    .hourly),
        ]

        Task {
            for (objectType, frequency) in deliveryTypes {
                guard let objectType else { continue }
                do {
                    try await store.enableBackgroundDelivery(for: objectType, frequency: frequency)
                } catch {
                    PredictionDebug.event(
                        "healthkit.backgroundDelivery.failed",
                        metadata: ["type": objectType.identifier, "error": error.localizedDescription],
                        logger: PredictionLog.health,
                        level: .error
                    )
                }
            }
        }

        // Stop any previous query before re-registering
        if let existing = workoutObserverQuery {
            store.stop(existing)
            workoutObserverQuery = nil
        }
        for query in healthDataObserverQueries {
            store.stop(query)
        }
        healthDataObserverQueries.removeAll()

        // Observer query fires on background queue when HealthKit has new workout data
        let query = HKObserverQuery(sampleType: workoutType, predicate: nil) { [weak self] _, completionHandler, error in
            defer { completionHandler() }
            guard let self, error == nil else { return }
            // Trigger widget recalculation — no MainActor needed, WidgetKit is thread-safe
            WidgetCenter.shared.reloadAllTimelines()
            PredictionDebug.event(
                "healthkit.backgroundObserver.workoutUpdate",
                metadata: [:],
                logger: PredictionLog.health
            )
            Task { @MainActor in
                await self.checkForNewWorkout()
            }
        }
        store.execute(query)
        workoutObserverQuery = query

        registerHealthDataObserver(for: bodyMassType, eventName: "bodyMass")
        registerHealthDataObserver(for: sleepAnalysisType, eventName: "sleepAnalysis")
        registerHealthDataObserver(for: breathingRateType, eventName: "breathingRate")
        registerHealthDataObserver(for: restingHeartRateType, eventName: "restingHeartRate")
        registerHealthDataObserver(for: heartRateVariabilityType, eventName: "heartRateVariability")
        registerHealthDataObserver(for: wristTemperatureType, eventName: "sleepingWristTemperature")
        registerHealthDataObserver(for: bodyTemperatureType, eventName: "bodyTemperature")
        registerHealthDataObserver(for: stepCountType, eventName: "stepCount")
        registerHealthDataObserver(for: walkingRunningDistanceType, eventName: "walkingRunningDistance")
        registerHealthDataObserver(for: activeEnergyType, eventName: "activeEnergy")
        registerWorkoutEffortObserver()
        registerEstimatedWorkoutEffortObserver()

        PredictionDebug.event(
            "healthkit.backgroundObservers.started",
            metadata: [:],
            logger: PredictionLog.health
        )
    }

    func writeMenstrualFlowIfNeeded(entry: CycleEntry, isNewCycleStart: Bool, enabled: Bool) async {
        guard enabled else {
            PredictionDebug.counter("HealthKitManager.writeMenstrualFlowIfNeeded.skippedDisabled")
            return
        }

        await requestAuthorizationIfNeeded()

        guard authorizationState == .authorized,
              let menstrualFlowType,
              let flow = entry.flow else {
            return
        }

        let metadata: [String: Any] = [
            HKMetadataKeyMenstrualCycleStart: isNewCycleStart,
        ]

        let sample = HKCategorySample(
            type: menstrualFlowType,
            value: flow.healthKitValue,
            start: entry.date,
            end: entry.date,
            metadata: metadata
        )

        do {
            try await store.save(sample)
            PredictionDebug.event(
                "healthkit.write.menstrualFlow.completed",
                metadata: [
                    "date": entry.date.formatted(.dateTime.year().month().day()),
                    "isNewCycleStart": isNewCycleStart ? "1" : "0",
                ],
                logger: PredictionLog.health
            )
        } catch {
            PredictionDebug.event(
                "healthkit.write.menstrualFlow.failed",
                metadata: [
                    "date": entry.date.formatted(.dateTime.year().month().day()),
                ],
                logger: PredictionLog.health,
                level: .error
            )
        }
    }

    func prepareMenstrualFlowImport(existingEntries: [CycleEntry]) async -> ImportPreview? {
        guard isAvailable, menstrualFlowType != nil else {
            authorizationState = .unavailable
            return nil
        }

        refreshAuthorizationState()

        guard canAttemptReadData else {
            return nil
        }

        let menstrualFlowSamples = await fetchCategorySamples(type: menstrualFlowType)
        let intermenstrualBleedingSamples = await fetchCategorySamples(type: intermenstrualBleedingType)
        let cervicalMucusSamples = await fetchCategorySamples(type: cervicalMucusType)
        let calendar = Calendar.current
        let existingEntriesByDate = PeriodTrackingReconciler.entriesByDay(existingEntries, calendar: calendar)
        var importedDays: [Date: ImportedHealthDay] = [:]

        for sample in menstrualFlowSamples {
            let normalizedDate = calendar.startOfDay(for: sample.startDate)

            guard let flow = FlowIntensity(healthKitValue: sample.value) else {
                continue
            }

            var day = importedDays[normalizedDate] ?? ImportedHealthDay(date: normalizedDate)
            day.apply(flow: flow)
            importedDays[normalizedDate] = day
        }

        for sample in intermenstrualBleedingSamples {
            let normalizedDate = calendar.startOfDay(for: sample.startDate)
            var day = importedDays[normalizedDate] ?? ImportedHealthDay(date: normalizedDate)
            day.apply(flow: .spotting)
            day.add(detail: String(localized: "settings.importPreview.intermenstrualBleeding"))
            importedDays[normalizedDate] = day
        }

        for sample in cervicalMucusSamples {
            let normalizedDate = calendar.startOfDay(for: sample.startDate)

            guard let detail = cervicalMucusDescription(for: sample.value) else {
                continue
            }

            var day = importedDays[normalizedDate] ?? ImportedHealthDay(date: normalizedDate)
            day.add(detail: detail)
            importedDays[normalizedDate] = day
        }

        let sortedCandidates = importedDays.values
            .sorted { $0.date < $1.date }
            .compactMap { importedDay -> ImportCandidate? in
                let existingEntry = existingEntriesByDate[importedDay.date]
                let flowToImport = existingEntry?.flow == nil ? importedDay.flow : nil
                let detailsToImport = detailsToImport(from: importedDay.details, existingNotes: existingEntry?.notes)

                guard flowToImport != nil || detailsToImport.isEmpty == false else {
                    return nil
                }

                return ImportCandidate(
                    date: importedDay.date,
                    flow: flowToImport,
                    details: detailsToImport
                )
            }

        return ImportPreview(
            candidates: sortedCandidates,
            earliestDate: sortedCandidates.first?.date,
            latestDate: sortedCandidates.last?.date,
            suggestedLastPeriodStart: latestPeriodStart(from: menstrualFlowSamples)
        )
    }

    func importMenstrualFlowEntries(
        modelContext: ModelContext,
        settings: CycleSettings,
        existingEntries: [CycleEntry],
        existingRecords: [CycleRecord],
        preview: ImportPreview
    ) -> Int {
        PredictionDebug.measure(
            "HealthKitManager.importMenstrualFlowEntries",
            metadata: [
                "candidates": "\(preview.candidates.count)",
                "existingEntries": "\(existingEntries.count)",
                "existingRecords": "\(existingRecords.count)",
            ]
        ) {
            guard preview.candidates.isEmpty == false else {
                return 0
            }

            let calendar = Calendar.current
            var existingEntriesByDate = PeriodTrackingReconciler.entriesByDay(existingEntries, calendar: calendar)

            for candidate in preview.candidates {
                if let existingEntry = existingEntriesByDate[candidate.date] {
                    if existingEntry.flow == nil {
                        existingEntry.flow = candidate.flow
                    }

                    if candidate.details.isEmpty == false {
                        existingEntry.notes = mergeImportedDetails(candidate.details, into: existingEntry.notes)
                    }

                    existingEntry.updatedAt = Date()
                    continue
                }

                let entry = CycleEntry(date: candidate.date)
                entry.flow = candidate.flow
                entry.notes = candidate.details.isEmpty ? nil : candidate.details.joined(separator: " • ")
                entry.createdAt = Date()
                entry.updatedAt = Date()
                modelContext.insert(entry)
                existingEntriesByDate[candidate.date] = entry
            }

            importCycleRecords(
                modelContext: modelContext,
                existingEntries: existingEntries,
                importedCandidates: preview.candidates,
                existingRecords: existingRecords,
                calendar: calendar
            )

            _ = PeriodTrackingReconciler().rebuildPredictionGroundTruth(
                settings: settings,
                modelContext: modelContext,
                periodGapLimit: 2
            )

            try? modelContext.save()
            let importedCount = preview.importableCount
            PredictionDebug.event(
                "import.completed",
                metadata: [
                    "source": "healthkit_menstrual_flow",
                    "count": "\(importedCount)",
                    "earliestDate": preview.earliestDate?.formatted(.dateTime.year().month().day()) ?? "-",
                    "latestDate": preview.latestDate?.formatted(.dateTime.year().month().day()) ?? "-",
                ],
                logger: PredictionLog.health,
                level: .info
            )
            PredictionDebug.snapshot(
                source: "HealthKitManager.importMenstrualFlowEntries",
                settings: settings,
                records: currentRecords(from: modelContext) ?? existingRecords
            )
            return importedCount
        }
    }

    func importWorkouts(
        modelContext: ModelContext,
        settings: CycleSettings,
        records: [CycleRecord],
        existingWorkouts: [WorkoutEntry]
    ) async -> Int {
        await PredictionDebug.measure(
            "HealthKitManager.importWorkouts",
            metadata: [
                "existingWorkouts": "\(existingWorkouts.count)",
                "records": "\(records.count)",
            ]
        ) {
            refreshAuthorizationState()

            guard canAttemptReadData else {
                return 0
            }

            let workouts = await fetchWorkouts()
            guard workouts.isEmpty == false else {
                return 0
            }

            let knownWorkoutIDs = Set(existingWorkouts.compactMap(\.healthKitUUID))
            let existingImportedWorkoutsByID: [String: WorkoutEntry] = existingWorkouts.reduce(into: [:]) { partialResult, workout in
                guard let healthKitUUID = workout.healthKitUUID,
                      partialResult[healthKitUUID] == nil else {
                    return
                }
                partialResult[healthKitUUID] = workout
            }
            let importedWorkoutIDsMissingEffort: Set<String> = Set(
                existingWorkouts.compactMap { workout -> String? in
                    guard let healthKitUUID = workout.healthKitUUID,
                          workout.rpe == nil else {
                        return nil
                    }
                    return healthKitUUID
                }
            )
            let calculator = CycleCalculator()
            let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
            let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
            var importedCount = 0
            var enrichedCount = 0
            let workoutsNeedingEffortLookup = workouts.filter { workout in
                let workoutID = workout.uuid.uuidString
                return knownWorkoutIDs.contains(workoutID) == false
                    || importedWorkoutIDsMissingEffort.contains(workoutID)
            }
            let effortScoresByWorkoutID = await fetchWorkoutEffortScores(for: workoutsNeedingEffortLookup)
            let existingImportedWithEffort = existingWorkouts.filter { $0.healthKitUUID != nil && $0.rpe != nil }.count

            for workout in workouts {
                let workoutID = workout.uuid.uuidString
                let importedEffort = effortScoresByWorkoutID[workoutID]

                if let existingWorkout = existingImportedWorkoutsByID[workoutID],
                   existingWorkout.rpe == nil,
                   let importedEffort {
                    existingWorkout.rpe = importedEffort
                    enrichedCount += 1
                }

                guard knownWorkoutIDs.contains(workoutID) == false else {
                    continue
                }

                let cycleDay = calculator.cycleDay(
                    from: settings.lastPeriodStartDate,
                    cycleLength: cycleLength,
                    referenceDate: workout.startDate
                )
                let phase = calculator.phase(
                    cycleDay: cycleDay,
                    periodDuration: periodDuration,
                    cycleLength: cycleLength
                )

                let entry = WorkoutEntry(
                    date: workout.startDate,
                    workoutType: workout.workoutActivityType.displayName,
                    durationSeconds: workout.duration,
                    activeEnergyKcal: activeEnergy(for: workout),
                    avgHeartRate: averageHeartRate(for: workout),
                    cycleDay: cycleDay,
                    phaseRaw: phase.rawValue,
                    healthKitUUID: workoutID,
                    rpe: importedEffort
                )

                modelContext.insert(entry)
                importedCount += 1
            }

            try? modelContext.save()
            let importedWithEffort = importedCount == 0 ? 0 : workouts.filter {
                knownWorkoutIDs.contains($0.uuid.uuidString) == false && effortScoresByWorkoutID[$0.uuid.uuidString] != nil
            }.count
            PredictionDebug.event(
                "import.completed",
                metadata: [
                    "source": "healthkit_workouts",
                    "count": "\(importedCount)",
                    "enriched": "\(enrichedCount)",
                    "fetched": "\(workouts.count)",
                    "abgleichNoetig": "\(workoutsNeedingEffortLookup.count)",
                    "anstrengungGefunden": "\(effortScoresByWorkoutID.count)",
                    "neuMitAnstrengung": "\(importedWithEffort)",
                    "bereitsMitAnstrengung": "\(existingImportedWithEffort)",
                ],
                logger: PredictionLog.health
            )
            return importedCount
        }
    }

    func importBodyMetrics(
        modelContext: ModelContext,
        settings: CycleSettings,
        records: [CycleRecord],
        existingMetrics: [BodyMetric]
    ) async -> Int {
        await PredictionDebug.measure(
            "HealthKitManager.importBodyMetrics",
            metadata: [
                "existingMetrics": "\(existingMetrics.count)",
                "records": "\(records.count)",
            ]
        ) {
            refreshAuthorizationState()

            guard canAttemptReadData else {
                return 0
            }

            let samples = await fetchQuantitySamples(type: bodyMassType)
            guard samples.isEmpty == false else {
                return 0
            }

            let knownMetricIDs = Set(existingMetrics.compactMap(\.healthKitUUID))
            let calendar = Calendar.current
            var metricsBySignature: [String: BodyMetric] = [:]
            for metric in existingMetrics {
                guard let weight = metric.weight else {
                    continue
                }

                metricsBySignature[bodyMetricSignature(for: metric.date, weight: weight, calendar: calendar)] = metric
            }

            let calculator = CycleCalculator()
            let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
            let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
            var importedCount = 0

            for sample in samples {
                let metricID = sample.uuid.uuidString

                guard knownMetricIDs.contains(metricID) == false else {
                    continue
                }

                let weight = sample.quantity.doubleValue(for: HKUnit.gramUnit(with: .kilo))
                let signature = bodyMetricSignature(for: sample.startDate, weight: weight, calendar: calendar)

                if let existingMetric = metricsBySignature[signature] {
                    let preservedSource = existingMetric.source
                    if existingMetric.healthKitUUID == nil {
                        existingMetric.healthKitUUID = metricID
                    }
                    if existingMetric.sourceRaw == nil {
                        existingMetric.source = preservedSource
                    }
                    continue
                }

                let cycleDay = calculator.cycleDay(
                    from: settings.lastPeriodStartDate,
                    cycleLength: cycleLength,
                    referenceDate: sample.startDate
                )
                let phase = calculator.phase(
                    cycleDay: cycleDay,
                    periodDuration: periodDuration,
                    cycleLength: cycleLength
                )

                let metric = BodyMetric(
                    date: sample.startDate,
                    weight: weight,
                    healthKitUUID: metricID,
                    sourceRaw: BodyMetricSource.appleHealth.rawValue,
                    phaseRaw: phase.rawValue,
                    cycleDay: cycleDay
                )

                modelContext.insert(metric)
                metricsBySignature[signature] = metric
                importedCount += 1
            }

            try? modelContext.save()
            PredictionDebug.event(
                "import.completed",
                metadata: [
                    "source": "healthkit_body_metrics",
                    "count": "\(importedCount)",
                    "fetched": "\(samples.count)",
                ],
                logger: PredictionLog.health
            )
            return importedCount
        }
    }

    func importDailyHealthContexts(
        modelContext: ModelContext,
        settings: CycleSettings,
        records: [CycleRecord],
        existingContexts: [DailyHealthContext],
        lookbackDays: Int = 60,
        progressHandler: ((Int, Int, String) -> Void)? = nil
    ) async -> Int {
        // Prevent concurrent imports regardless of which call site triggered this.
        // The flag is @MainActor so the check and set are atomic between await points.
        guard !isDailySyncRunning else {
            PredictionDebug.event(
                "healthkit.importDailyContexts.skippedAlreadyRunning",
                metadata: [:],
                logger: PredictionLog.health
            )
            return 0
        }
        isDailySyncRunning = true
        defer { isDailySyncRunning = false }

        return await PredictionDebug.measure(
            "HealthKitManager.importDailyHealthContexts",
            metadata: [
                "existingContexts": "\(existingContexts.count)",
                "records": "\(records.count)",
                "lookbackDays": "\(lookbackDays)",
            ]
        ) {
            refreshAuthorizationState()

            guard canAttemptReadData else {
                return 0
            }

            let calendar = Calendar.current
            let endDate = calendar.startOfDay(for: .now)
            let startDate = calendar.date(byAdding: .day, value: -lookbackDays, to: endDate) ?? endDate
            let importStepCount = 9

            // Alle HealthKit-Daten zuerst laden (sequenziell mit Fortschrittsanzeige)
            let sleepSamples = await fetchSleepSamples(startDate: startDate, endDate: .now)
            progressHandler?(1, importStepCount, "Schlaf wird geladen")

            let breathingSamples = await fetchQuantitySamples(type: breathingRateType, startDate: startDate, endDate: .now)
            progressHandler?(2, importStepCount, "Atemfrequenz wird geladen")

            let restingHeartRateSamples = await fetchQuantitySamples(type: restingHeartRateType, startDate: startDate, endDate: .now)
            progressHandler?(3, importStepCount, "Ruhepuls wird geladen")

            let variabilitySamples = await fetchQuantitySamples(type: heartRateVariabilityType, startDate: startDate, endDate: .now)
            progressHandler?(4, importStepCount, "Herzfrequenzvariabilität wird geladen")

            let wristTemperatureSamples = await fetchQuantitySamples(type: wristTemperatureType, startDate: startDate, endDate: .now)
            let bodyTemperatureSamples = await fetchQuantitySamples(type: bodyTemperatureType, startDate: startDate, endDate: .now)
            progressHandler?(5, importStepCount, "Temperatur wird geladen")

            let stepSamples = await fetchQuantitySamples(type: stepCountType, startDate: startDate, endDate: .now)
            progressHandler?(6, importStepCount, "Schritte werden geladen")

            let distanceSamples = await fetchQuantitySamples(type: walkingRunningDistanceType, startDate: startDate, endDate: .now)
            progressHandler?(7, importStepCount, "Geh- und Laufstrecke wird geladen")

            let activeEnergySamples = await fetchQuantitySamples(type: activeEnergyType, startDate: startDate, endDate: .now)
            progressHandler?(8, importStepCount, "Aktivitätsenergie wird geladen")

            // Schwere Berechnungen vom Main Thread wegbewegen (nonisolated, läuft im Hintergrund)
            let (dailySleep, dailyBreathingRate, dailyRestingHeartRate, dailyHeartRateVariability,
                 wristTemperatureByDay, bodyTemperatureByDay, dailySteps, dailyDistance, dailyActiveEnergy) =
                await Task.detached(priority: .utility) { [self, calendar] in
                    (
                         self.buildDailySleepContexts(from: sleepSamples, calendar: calendar),
                        self.averageValuesByDay(from: breathingSamples, unit: HKUnit.count().unitDivided(by: .minute()), calendar: calendar),
                        self.latestValuesByDay(from: restingHeartRateSamples, unit: HKUnit.count().unitDivided(by: .minute()), calendar: calendar),
                        self.latestValuesByDay(from: variabilitySamples, unit: HKUnit.secondUnit(with: .milli), calendar: calendar),
                        self.latestValuesByDay(from: wristTemperatureSamples, unit: .degreeCelsius(), calendar: calendar),
                        self.latestValuesByDay(from: bodyTemperatureSamples, unit: .degreeCelsius(), calendar: calendar),
                        self.summedValuesByDay(from: stepSamples, unit: .count(), calendar: calendar),
                        self.summedValuesByDay(from: distanceSamples, unit: .meter(), calendar: calendar),
                        self.summedValuesByDay(from: activeEnergySamples, unit: .kilocalorie(), calendar: calendar)
                    )
                }.value

            let calculator = CycleCalculator()
            let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
            let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
            let contextsByDay = Dictionary(uniqueKeysWithValues: existingContexts.map { (calendar.startOfDay(for: $0.date), $0) })
            var changedCount = 0

            for day in calendar.dayRange(from: startDate, through: endDate) {
                let cycleDay = calculator.cycleDay(
                    from: settings.lastPeriodStartDate,
                    cycleLength: cycleLength,
                    referenceDate: day
                )
                let phase = calculator.phase(
                    cycleDay: cycleDay,
                    periodDuration: periodDuration,
                    cycleLength: cycleLength
                )

                let context = contextsByDay[day] ?? DailyHealthContext(date: day)
                let didChange = applyDailyHealthData(
                    to: context,
                    day: day,
                    sleepContexts: dailySleep,
                    breathingRateByDay: dailyBreathingRate,
                    restingHeartRateByDay: dailyRestingHeartRate,
                    heartRateVariabilityByDay: dailyHeartRateVariability,
                    wristTemperatureByDay: wristTemperatureByDay,
                    bodyTemperatureByDay: bodyTemperatureByDay,
                    stepCountByDay: dailySteps,
                    distanceByDay: dailyDistance,
                    activeEnergyByDay: dailyActiveEnergy,
                    cycleDay: cycleDay,
                    phase: phase
                )

                if contextsByDay[day] == nil {
                    modelContext.insert(context)
                    changedCount += 1
                } else if didChange {
                    changedCount += 1
                }
            }

            if changedCount > 0 {
                try? modelContext.save()
            }

            progressHandler?(9, importStepCount, "Tagesdaten werden gespeichert")

            PredictionDebug.event(
                "import.completed",
                metadata: [
                    "source": "healthkit_daily_health_contexts",
                    "count": "\(changedCount)",
                ],
                logger: PredictionLog.health
            )

            return changedCount
        }
    }

    func synchronizeDailyHealthContextsWithVisibleProgress(
        modelContext: ModelContext,
        settings: CycleSettings,
        records: [CycleRecord],
        lookbackDays: Int = 60
    ) async -> (changedCount: Int, contexts: [DailyHealthContext], snapshot: RecoverySnapshot?) {
        let totalSteps = 10

        guard settings.healthKitSyncEnabled else {
            dailyHealthSyncStatus = DailyHealthSyncStatus(
                state: .failed,
                title: "Apple Health ist nicht aktiviert",
                detail: "Aktiviere die Synchronisierung in den Einstellungen.",
                completedSteps: 0,
                totalSteps: totalSteps
            )
            return (0, [], nil)
        }

        refreshAuthorizationState()
        guard canAttemptReadData else {
            dailyHealthSyncStatus = DailyHealthSyncStatus(
                state: .failed,
                title: "Apple Health ist nicht verfügbar",
                detail: "Bitte prüfe die Berechtigung für Gesundheitsdaten.",
                completedSteps: 0,
                totalSteps: totalSteps
            )
            return (0, [], nil)
        }

        dailyHealthSyncStatus = DailyHealthSyncStatus(
            state: .synchronizing,
            title: "Daten werden synchronisiert",
            detail: "Apple-Health-Daten werden geladen.",
            completedSteps: 0,
            totalSteps: totalSteps
        )

        let existingContexts = (try? modelContext.fetch(FetchDescriptor<DailyHealthContext>())) ?? []
        let changedCount = await importDailyHealthContexts(
            modelContext: modelContext,
            settings: settings,
            records: records,
            existingContexts: existingContexts,
            lookbackDays: lookbackDays,
            progressHandler: { [weak self] completedSteps, importStepCount, detail in
                guard let self else { return }
                self.dailyHealthSyncStatus = DailyHealthSyncStatus(
                    state: .synchronizing,
                    title: "Daten werden synchronisiert",
                    detail: detail,
                    completedSteps: completedSteps,
                    totalSteps: importStepCount + 1
                )
            }
        )

        dailyHealthSyncStatus = DailyHealthSyncStatus(
            state: .synchronizing,
            title: "Daten werden synchronisiert",
            detail: "Erholung wird aktualisiert",
            completedSteps: 9,
            totalSteps: totalSteps
        )

        let snapshot = await fetchRecoverySnapshot(settings: settings, records: records)
        let updatedContexts = (try? modelContext.fetch(FetchDescriptor<DailyHealthContext>())) ?? []
        UserDefaults.standard.set(Date(), forKey: lastDailyHealthSyncDateKey)

        dailyHealthSyncStatus = DailyHealthSyncStatus(
            state: .synchronized,
            title: "Synchronisiert",
            detail: "Apple-Health-Daten sind aktuell.",
            completedSteps: totalSteps,
            totalSteps: totalSteps
        )

        return (changedCount, updatedContexts, snapshot)
    }

    func synchronizeDailyHealthContextsAutomatically(lookbackDays: Int = 60) async {
        guard isAvailable else {
            PredictionDebug.event(
                "healthkit.autoDailySync.skippedUnavailable",
                metadata: [:],
                logger: PredictionLog.health
            )
            return
        }

        guard !isDailySyncRunning else {
            PredictionDebug.event(
                "healthkit.autoDailySync.skippedAlreadyRunning",
                metadata: [:],
                logger: PredictionLog.health
            )
            return
        }

        let now = Date()
        if let lastSyncDate = UserDefaults.standard.object(forKey: lastDailyHealthSyncDateKey) as? Date,
           now.timeIntervalSince(lastSyncDate) < 300 {
            PredictionDebug.event(
                "healthkit.autoDailySync.skippedRecent",
                metadata: [
                    "secondsSinceLastSync": PredictionDebug.format(now.timeIntervalSince(lastSyncDate))
                ],
                logger: PredictionLog.health
            )
            return
        }
        PredictionDebug.event(
            "healthkit.autoDailySync.triggered",
            metadata: [
                "lookbackDays": "\(lookbackDays)",
            ],
            logger: PredictionLog.health,
            level: .info
        )

        let container = AppModelContainer.make()
        let modelContext = ModelContext(container)

        let settings = try? modelContext.fetch(FetchDescriptor<CycleSettings>())

        guard let resolvedSettings = settings?.first,
              resolvedSettings.healthKitSyncEnabled else {
            return
        }

        let records = (try? modelContext.fetch(FetchDescriptor<CycleRecord>())) ?? []
        let contexts = (try? modelContext.fetch(FetchDescriptor<DailyHealthContext>())) ?? []
        let changedCount = await importDailyHealthContexts(
            modelContext: modelContext,
            settings: resolvedSettings,
            records: records,
            existingContexts: contexts,
            lookbackDays: lookbackDays
        )
        UserDefaults.standard.set(now, forKey: lastDailyHealthSyncDateKey)
        PredictionDebug.event(
            "healthkit.autoDailySync.completed",
            metadata: [
                "changedCount": "\(changedCount)",
                "existingContexts": "\(contexts.count)",
            ],
            logger: PredictionLog.health,
            level: .info
        )
    }

    func synchronizeWorkoutsAutomatically() async {
        guard isAvailable else {
            PredictionDebug.event(
                "healthkit.autoWorkoutSync.skippedUnavailable",
                metadata: [:],
                logger: PredictionLog.health
            )
            return
        }

        guard !isWorkoutSyncRunning else {
            PredictionDebug.event(
                "healthkit.autoWorkoutSync.skippedAlreadyRunning",
                metadata: [:],
                logger: PredictionLog.health
            )
            return
        }

        let now = Date()
        if let lastSyncDate = UserDefaults.standard.object(forKey: lastWorkoutSyncDateKey) as? Date,
           now.timeIntervalSince(lastSyncDate) < 300 {
            PredictionDebug.counter("HealthKitManager.synchronizeWorkoutsAutomatically.skippedRecent")
            PredictionDebug.event(
                "healthkit.autoWorkoutSync.skippedRecent",
                metadata: [
                    "secondsSinceLastSync": PredictionDebug.format(now.timeIntervalSince(lastSyncDate))
                ],
                logger: PredictionLog.health
            )
            return
        }
        isWorkoutSyncRunning = true
        defer { isWorkoutSyncRunning = false }

        PredictionDebug.event(
            "healthkit.autoWorkoutSync.triggered",
            metadata: [:],
            logger: PredictionLog.health,
            level: .info
        )

        let container = AppModelContainer.make()
        let modelContext = ModelContext(container)

        let settings = try? modelContext.fetch(FetchDescriptor<CycleSettings>())

        guard let resolvedSettings = settings?.first,
              resolvedSettings.healthKitSyncEnabled else {
            return
        }

        let records = (try? modelContext.fetch(FetchDescriptor<CycleRecord>())) ?? []
        let workouts = (try? modelContext.fetch(FetchDescriptor<WorkoutEntry>())) ?? []
        let changedCount = await importWorkouts(
            modelContext: modelContext,
            settings: resolvedSettings,
            records: records,
            existingWorkouts: workouts
        )
        UserDefaults.standard.set(now, forKey: lastWorkoutSyncDateKey)
        isWorkoutSyncRunning = false
        PredictionDebug.event(
            "healthkit.autoWorkoutSync.completed",
            metadata: [
                "changedCount": "\(changedCount)",
                "existingWorkouts": "\(workouts.count)",
            ],
            logger: PredictionLog.health,
            level: .info
        )
    }

    private var authorizationStateLabel: String {
        switch authorizationState {
        case .unknown:
            "unknown"
        case .unavailable:
            "unavailable"
        case .authorized:
            "authorized"
        case .denied:
            "denied"
        }
    }

    private func currentRecords(from modelContext: ModelContext) -> [CycleRecord]? {
        try? modelContext.fetch(
            FetchDescriptor<CycleRecord>(
                sortBy: [SortDescriptor(\.startDate, order: .reverse)]
            )
        )
    }

    func fetchRecoverySnapshot(
        settings: CycleSettings,
        records: [CycleRecord]
    ) async -> RecoverySnapshot? {
        refreshAuthorizationState()

        guard canAttemptReadData else {
            return nil
        }

        let bpmUnit = HKUnit.count().unitDivided(by: .minute())
        let msUnit = HKUnit.secondUnit(with: .milli)

        async let sleepHours = averageSleepHoursLast7Days()
        async let restingHeartRate = latestQuantityValue(
            type: restingHeartRateType,
            unit: bpmUnit
        )
        async let hrv = latestQuantityValue(
            type: heartRateVariabilityType,
            unit: msUnit
        )
        async let baselineRHR = medianQuantityOverDays(
            type: restingHeartRateType,
            unit: bpmUnit,
            days: 30
        )
        async let baselineHRV = medianQuantityOverDays(
            type: heartRateVariabilityType,
            unit: msUnit,
            days: 30
        )
        let resolvedTemperature = await temperatureMetrics(settings: settings, records: records)

        return RecoverySnapshot(
            averageSleepHours: await sleepHours,
            restingHeartRate: await restingHeartRate,
            heartRateVariability: await hrv,
            temperatureDeltaCelsius: resolvedTemperature.delta,
            isLutealTemperatureConfirmed: resolvedTemperature.confirmed,
            baselineHRV: await baselineHRV,
            baselineRHR: await baselineRHR
        )
    }

    private func importCycleRecords(
        modelContext: ModelContext,
        existingEntries: [CycleEntry],
        importedCandidates: [ImportCandidate],
        existingRecords: [CycleRecord],
        calendar: Calendar
    ) {
        var flowDates = Set<Date>()

        for entry in existingEntries {
            guard let flow = entry.flow, flow != .spotting else { continue }
            flowDates.insert(calendar.startOfDay(for: entry.date))
        }

        for candidate in importedCandidates {
            guard let flow = candidate.flow, flow != .spotting else { continue }
            flowDates.insert(candidate.date)
        }

        let sortedDates = flowDates.sorted()
        guard !sortedDates.isEmpty else { return }

        var runs: [(start: Date, end: Date)] = []
        var currentStart = sortedDates[0]
        var currentEnd = sortedDates[0]

        for date in sortedDates.dropFirst() {
            let gap = calendar.dateComponents([.day], from: currentEnd, to: date).day ?? 0
            if gap <= 2 {
                currentEnd = date
            } else {
                runs.append((currentStart, currentEnd))
                currentStart = date
                currentEnd = date
            }
        }
        runs.append((currentStart, currentEnd))

        let existingStartDates = Set(existingRecords.map { calendar.startOfDay(for: $0.startDate) })

        for (index, run) in runs.enumerated() {
            let normalizedStart = calendar.startOfDay(for: run.start)
            guard existingStartDates.contains(normalizedStart) == false else { continue }

            let nextStart = runs.indices.contains(index + 1) ? runs[index + 1].start : nil
            let calculatedLength = nextStart.flatMap { next in
                let gap = calendar.dateComponents([.day], from: normalizedStart, to: next).day ?? 0
                return (21...45).contains(gap) ? gap : nil
            }

            let periodDuration = (calendar.dateComponents([.day], from: run.start, to: run.end).day ?? 0) + 1

            modelContext.insert(CycleRecord(
                startDate: normalizedStart,
                endDate: run.end,
                calculatedLength: calculatedLength,
                periodDuration: periodDuration,
                source: "healthkit"
            ))
        }
    }

    private func fetchCategorySamples(
        type: HKCategoryType?,
        startDate: Date? = nil,
        endDate: Date? = nil
    ) async -> [HKCategorySample] {
        guard let type else {
            return []
        }

        let predicate = makePredicate(startDate: startDate, endDate: endDate)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: type,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [
                    NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)
                ]
            ) { _, samples, _ in
                let categorySamples = (samples as? [HKCategorySample]) ?? []
                continuation.resume(returning: categorySamples)
            }

            store.execute(query)
        }
    }

    private func fetchWorkouts() async -> [HKWorkout] {
        await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: workoutType,
                predicate: nil,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [
                    NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
                ]
            ) { _, samples, _ in
                continuation.resume(returning: (samples as? [HKWorkout]) ?? [])
            }

            store.execute(query)
        }
    }

    private func fetchQuantitySamples(
        type: HKQuantityType?,
        startDate: Date? = nil,
        endDate: Date? = nil,
        limit: Int = HKObjectQueryNoLimit
    ) async -> [HKQuantitySample] {
        guard let type else {
            return []
        }

        let predicate = makePredicate(startDate: startDate, endDate: endDate)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: type,
                predicate: predicate,
                limit: limit,
                sortDescriptors: [
                    NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
                ]
            ) { _, samples, _ in
                continuation.resume(returning: (samples as? [HKQuantitySample]) ?? [])
            }

            store.execute(query)
        }
    }

    private func fetchSleepSamples(
        startDate: Date,
        endDate: Date
    ) async -> [HKCategorySample] {
        guard let sleepAnalysisType else {
            return []
        }

        let predicate = makePredicate(startDate: startDate, endDate: endDate)

        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sleepAnalysisType,
                predicate: predicate,
                limit: HKObjectQueryNoLimit,
                sortDescriptors: [
                    NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
                ]
            ) { _, samples, _ in
                continuation.resume(returning: (samples as? [HKCategorySample]) ?? [])
            }

            store.execute(query)
        }
    }

    private func latestQuantityValue(type: HKQuantityType?, unit: HKUnit) async -> Double? {
        let samples = await fetchQuantitySamples(type: type, limit: 1)
        return samples.first?.quantity.doubleValue(for: unit)
    }

    /// Returns the median value across all samples in the last `days` days.
    /// Returns nil when fewer than `minSamples` samples are available.
    private func medianQuantityOverDays(
        type: HKQuantityType?,
        unit: HKUnit,
        days: Int,
        minSamples: Int = 7
    ) async -> Double? {
        let startDate = Calendar.current.date(byAdding: .day, value: -days, to: .now) ?? .now
        let samples = await fetchQuantitySamples(type: type, startDate: startDate, endDate: .now)
        guard samples.count >= minSamples else { return nil }
        let values = samples.map { $0.quantity.doubleValue(for: unit) }.sorted()
        let mid = values.count / 2
        return values.count.isMultiple(of: 2)
            ? (values[mid - 1] + values[mid]) / 2
            : values[mid]
    }

    private func averageSleepHoursLast7Days() async -> Double? {
        let calendar = Calendar.current
        let endDate = calendar.startOfDay(for: .now)
        let startDate = calendar.date(byAdding: .day, value: -7, to: endDate) ?? endDate
        let samples = await fetchSleepSamples(startDate: startDate, endDate: .now)
        guard samples.isEmpty == false else {
            return nil
        }

        let asleepValues = Set([
            HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
            HKCategoryValueSleepAnalysis.asleepCore.rawValue,
            HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
            HKCategoryValueSleepAnalysis.asleepREM.rawValue,
        ])

        let asleepSamples = samples
            .filter { asleepValues.contains($0.value) }
            .sorted { $0.startDate < $1.startDate }

        var mergedIntervals: [(start: Date, end: Date)] = []
        for sample in asleepSamples {
            if !mergedIntervals.isEmpty,
               sample.startDate <= mergedIntervals[mergedIntervals.count - 1].end {
                let lastEnd = mergedIntervals[mergedIntervals.count - 1].end
                mergedIntervals[mergedIntervals.count - 1] = (mergedIntervals[mergedIntervals.count - 1].start, max(lastEnd, sample.endDate))
            } else {
                mergedIntervals.append((sample.startDate, sample.endDate))
            }
        }

        let totalSeconds = mergedIntervals.reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) }

        guard totalSeconds > 0 else {
            return nil
        }

        return totalSeconds / 3600 / 7
    }

    private func temperatureMetrics(
        settings: CycleSettings,
        records: [CycleRecord]
    ) async -> (delta: Double?, confirmed: Bool) {
        let calendar = Calendar.current
        let startDate = calendar.date(byAdding: .day, value: -60, to: .now) ?? .now
        var samples = await fetchQuantitySamples(type: wristTemperatureType, startDate: startDate, endDate: .now)

        if samples.isEmpty {
            samples = await fetchQuantitySamples(type: bodyTemperatureType, startDate: startDate, endDate: .now)
        }

        guard samples.count >= 7 else {
            return (nil, false)
        }

        let calculator = CycleCalculator()
        let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let ovulationDay = calculator.predictedOvulationDay(for: cycleLength)

        let follicularValues = samples.compactMap { sample -> Double? in
            let cycleDay = calculator.cycleDay(
                from: settings.lastPeriodStartDate,
                cycleLength: cycleLength,
                referenceDate: sample.startDate
            )

            guard (6..<ovulationDay).contains(cycleDay) else {
                return nil
            }

            return sample.quantity.doubleValue(for: .degreeCelsius())
        }

        let lutealValues = samples.compactMap { sample -> Double? in
            let cycleDay = calculator.cycleDay(
                from: settings.lastPeriodStartDate,
                cycleLength: cycleLength,
                referenceDate: sample.startDate
            )

            guard (ovulationDay...(ovulationDay + 6)).contains(cycleDay) else {
                return nil
            }

            return sample.quantity.doubleValue(for: .degreeCelsius())
        }

        guard follicularValues.count >= 2, lutealValues.count >= 2 else {
            return (nil, false)
        }

        let follicularAverage = follicularValues.reduce(0, +) / Double(follicularValues.count)
        let lutealAverage = lutealValues.reduce(0, +) / Double(lutealValues.count)
        let delta = lutealAverage - follicularAverage

        return (delta, delta >= 0.2)
    }

    private func activeEnergy(for workout: HKWorkout) -> Double? {
        if let activeEnergyType,
           let quantity = workout.statistics(for: activeEnergyType)?.sumQuantity() {
            return quantity.doubleValue(for: .kilocalorie())
        }

        return nil
    }

    private func averageHeartRate(for workout: HKWorkout) -> Double? {
        guard let heartRateType,
              let quantity = workout.statistics(for: heartRateType)?.averageQuantity() else {
            return nil
        }

        return quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
    }

    private func makePredicate(startDate: Date?, endDate: Date?) -> NSPredicate? {
        guard startDate != nil || endDate != nil else {
            return nil
        }

        return HKQuery.predicateForSamples(
            withStart: startDate,
            end: endDate,
            options: .strictStartDate
        )
    }

    private func latestPeriodStart(from samples: [HKCategorySample]) -> Date? {
        let calendar = Calendar.current
        let uniqueDates = Array<Date>(
            Set<Date>(
                samples.compactMap { sample in
                    guard let flow = FlowIntensity(healthKitValue: sample.value),
                          flow != .spotting else {
                        return nil
                    }

                    return calendar.startOfDay(for: sample.startDate)
                }
            )
        )
        .sorted()

        return latestRunStart(fromSortedDates: uniqueDates, calendar: calendar)
    }

    private func latestRunStart(fromSortedDates dates: [Date], calendar: Calendar) -> Date? {
        guard let firstDate = dates.first else {
            return nil
        }

        var currentRunStart = firstDate
        var latestRunStart = firstDate
        var previousDate = firstDate

        for date in dates.dropFirst() {
            let gap = calendar.dateComponents([.day], from: previousDate, to: date).day ?? 0

            if gap > 2 {
                currentRunStart = date
            }

            latestRunStart = currentRunStart
            previousDate = date
        }

        return latestRunStart
    }

    private func bodyMetricSignature(for date: Date, weight: Double, calendar: Calendar) -> String {
        let normalizedDate = calendar.startOfDay(for: date)
        let roundedWeight = Int((weight * 10).rounded())
        return "\(normalizedDate.timeIntervalSinceReferenceDate)|\(roundedWeight)"
    }

    private func registerHealthDataObserver(for sampleType: HKSampleType?, eventName: String) {
        guard let sampleType else {
            return
        }

        let query = HKObserverQuery(sampleType: sampleType, predicate: nil) { [weak self] _, completionHandler, error in
            defer { completionHandler() }
            guard let self, error == nil else { return }

            PredictionDebug.event(
                "healthkit.backgroundObserver.dailyHealthUpdate",
                metadata: ["type": eventName],
                logger: PredictionLog.health
            )

            Task { @MainActor in
                await self.synchronizeDailyHealthContextsAutomatically()
            }
        }

        store.execute(query)
        healthDataObserverQueries.append(query)
    }

    private func registerWorkoutEffortObserver() {
        guard let workoutEffortScoreType else {
            return
        }

        let query = HKObserverQuery(sampleType: workoutEffortScoreType, predicate: nil) { [weak self] _, completionHandler, error in
            defer { completionHandler() }
            guard let self, error == nil else { return }

            PredictionDebug.event(
                "healthkit.backgroundObserver.workoutEffortUpdate",
                metadata: [:],
                logger: PredictionLog.health
            )

            Task { @MainActor in
                await self.synchronizeWorkoutsAutomatically()
            }
        }

        store.execute(query)
        healthDataObserverQueries.append(query)
    }

    private func registerEstimatedWorkoutEffortObserver() {
        guard let estimatedWorkoutEffortScoreType else {
            return
        }

        let query = HKObserverQuery(sampleType: estimatedWorkoutEffortScoreType, predicate: nil) { [weak self] _, completionHandler, error in
            defer { completionHandler() }
            guard let self, error == nil else { return }

            PredictionDebug.event(
                "healthkit.backgroundObserver.estimatedWorkoutEffortUpdate",
                metadata: [:],
                logger: PredictionLog.health
            )

            Task { @MainActor in
                await self.synchronizeWorkoutsAutomatically()
            }
        }

        store.execute(query)
        healthDataObserverQueries.append(query)
    }

    nonisolated private func buildDailySleepContexts(
        from samples: [HKCategorySample],
        calendar: Calendar
    ) -> [Date: DailySleepContext] {
        let asleepValues = Set([
            HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
            HKCategoryValueSleepAnalysis.asleepCore.rawValue,
            HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
            HKCategoryValueSleepAnalysis.asleepREM.rawValue,
        ])

        let deepValue = HKCategoryValueSleepAnalysis.asleepDeep.rawValue
        let remValue = HKCategoryValueSleepAnalysis.asleepREM.rawValue

        let asleepSamples = samples
            .filter { asleepValues.contains($0.value) }
            .sorted { $0.startDate < $1.startDate }

        var groupedIntervals: [Date: [(start: Date, end: Date)]] = [:]
        var groupedDeepIntervals: [Date: [(start: Date, end: Date)]] = [:]
        var groupedREMIntervals: [Date: [(start: Date, end: Date)]] = [:]

        for sample in asleepSamples {
            let wakeDay = calendar.startOfDay(for: sample.endDate)
            groupedIntervals[wakeDay, default: []].append((start: sample.startDate, end: sample.endDate))
            if sample.value == deepValue {
                groupedDeepIntervals[wakeDay, default: []].append((start: sample.startDate, end: sample.endDate))
            } else if sample.value == remValue {
                groupedREMIntervals[wakeDay, default: []].append((start: sample.startDate, end: sample.endDate))
            }
        }

        var dailyContexts: [Date: DailySleepContext] = [:]

        for (day, intervals) in groupedIntervals {
            let mergedIntervals = mergeIntervals(intervals.sorted { $0.start < $1.start })
            let totalSleepHours = mergedIntervals.reduce(0.0) { partialResult, interval in
                partialResult + interval.end.timeIntervalSince(interval.start) / 3600
            }

            guard totalSleepHours > 0,
                  let sleepStart = mergedIntervals.first?.start,
                  let wakeUp = mergedIntervals.last?.end else {
                continue
            }

            let deepMinutes: Double? = groupedDeepIntervals[day].map { intervals in
                mergeIntervals(intervals.sorted { $0.start < $1.start })
                    .reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) / 60 }
            }
            let remMinutes: Double? = groupedREMIntervals[day].map { intervals in
                mergeIntervals(intervals.sorted { $0.start < $1.start })
                    .reduce(0.0) { $0 + $1.end.timeIntervalSince($1.start) / 60 }
            }

            dailyContexts[day] = DailySleepContext(
                date: day,
                sleepDurationHours: totalSleepHours,
                sleepStartDate: sleepStart,
                wakeUpDate: wakeUp,
                deepSleepMinutes: deepMinutes,
                remSleepMinutes: remMinutes
            )
        }

        let sortedDays = dailyContexts.keys.sorted()
        for day in sortedDays {
            guard let current = dailyContexts[day] else {
                continue
            }

            let comparisonDays = sortedDays
                .filter { $0 <= day }
                .suffix(7)
                .compactMap { dailyContexts[$0] }

            guard comparisonDays.count >= 3 else {
                continue
            }

            let bedtimes = comparisonDays.map { shiftedClockMinutes(for: $0.sleepStartDate, calendar: calendar) }
            let wakeTimes = comparisonDays.map { shiftedClockMinutes(for: $0.wakeUpDate, calendar: calendar) }
            let bedtimeMedian = median(of: bedtimes)
            let wakeTimeMedian = median(of: wakeTimes)

            let bedtimeVariance = abs(shiftedClockMinutes(for: current.sleepStartDate, calendar: calendar) - bedtimeMedian)
            let wakeVariance = abs(shiftedClockMinutes(for: current.wakeUpDate, calendar: calendar) - wakeTimeMedian)
            let averageVariance = (bedtimeVariance + wakeVariance) / 2
            let consistencyScore = max(0, 100 - averageVariance)

            dailyContexts[day]?.sleepScheduleVarianceMinutes = averageVariance
            dailyContexts[day]?.sleepConsistencyScore = consistencyScore
        }

        return dailyContexts
    }

    nonisolated private func latestValuesByDay(
        from samples: [HKQuantitySample],
        unit: HKUnit,
        calendar: Calendar
    ) -> [Date: Double] {
        var valuesByDay: [Date: (date: Date, value: Double)] = [:]

        for sample in samples {
            let day = calendar.startOfDay(for: sample.startDate)
            let value = sample.quantity.doubleValue(for: unit)
            if let current = valuesByDay[day], current.date >= sample.startDate {
                continue
            }
            valuesByDay[day] = (sample.startDate, value)
        }

        return valuesByDay.mapValues(\.value)
    }

    nonisolated private func averageValuesByDay(
        from samples: [HKQuantitySample],
        unit: HKUnit,
        calendar: Calendar
    ) -> [Date: Double] {
        let grouped = Dictionary(grouping: samples) { sample in
            calendar.startOfDay(for: sample.startDate)
        }

        return grouped.reduce(into: [:]) { partialResult, item in
            let values = item.value.map { $0.quantity.doubleValue(for: unit) }
            guard values.isEmpty == false else {
                return
            }
            partialResult[item.key] = values.reduce(0, +) / Double(values.count)
        }
    }

    nonisolated private func summedValuesByDay(
        from samples: [HKQuantitySample],
        unit: HKUnit,
        calendar: Calendar
    ) -> [Date: Double] {
        let grouped = Dictionary(grouping: samples) { sample in
            calendar.startOfDay(for: sample.startDate)
        }

        return grouped.reduce(into: [:]) { partialResult, item in
            partialResult[item.key] = item.value.reduce(0.0) { partialResult, sample in
                partialResult + sample.quantity.doubleValue(for: unit)
            }
        }
    }

    private func applyDailyHealthData(
        to context: DailyHealthContext,
        day: Date,
        sleepContexts: [Date: DailySleepContext],
        breathingRateByDay: [Date: Double],
        restingHeartRateByDay: [Date: Double],
        heartRateVariabilityByDay: [Date: Double],
        wristTemperatureByDay: [Date: Double],
        bodyTemperatureByDay: [Date: Double],
        stepCountByDay: [Date: Double],
        distanceByDay: [Date: Double],
        activeEnergyByDay: [Date: Double],
        cycleDay: Int,
        phase: CyclePhase
    ) -> Bool {
        let sleepContext = sleepContexts[day]
        let walkingDistanceMeters = distanceByDay[day]
        let newTemperature = wristTemperatureByDay[day] ?? bodyTemperatureByDay[day]

        let newValues = DailyHealthContextValues(
            sleepDurationHours: sleepContext?.sleepDurationHours,
            sleepStartDate: sleepContext?.sleepStartDate,
            wakeUpDate: sleepContext?.wakeUpDate,
            sleepConsistencyScore: sleepContext?.sleepConsistencyScore,
            sleepScheduleVarianceMinutes: sleepContext?.sleepScheduleVarianceMinutes,
            deepSleepMinutes: sleepContext?.deepSleepMinutes,
            remSleepMinutes: sleepContext?.remSleepMinutes,
            breathingRateDuringSleep: breathingRateByDay[day],
            restingHeartRate: restingHeartRateByDay[day],
            heartRateVariability: heartRateVariabilityByDay[day],
            temperatureMeasurementCelsius: newTemperature,
            stepCount: stepCountByDay[day],
            walkingRunningDistanceKilometers: walkingDistanceMeters.map { $0 / 1000 },
            activeEnergyKilocalories: activeEnergyByDay[day],
            cycleDay: cycleDay,
            phaseRaw: phase.rawValue
        )

        let oldValues = DailyHealthContextValues(from: context)
        guard oldValues != newValues || Calendar.current.startOfDay(for: context.date) != day else {
            return false
        }

        context.date = day
        context.sleepDurationHours = newValues.sleepDurationHours
        context.sleepStartDate = newValues.sleepStartDate
        context.wakeUpDate = newValues.wakeUpDate
        context.sleepConsistencyScore = newValues.sleepConsistencyScore
        context.sleepScheduleVarianceMinutes = newValues.sleepScheduleVarianceMinutes
        context.deepSleepMinutes = newValues.deepSleepMinutes
        context.remSleepMinutes = newValues.remSleepMinutes
        context.breathingRateDuringSleep = newValues.breathingRateDuringSleep
        context.restingHeartRate = newValues.restingHeartRate
        context.heartRateVariability = newValues.heartRateVariability
        context.temperatureMeasurementCelsius = newValues.temperatureMeasurementCelsius
        context.stepCount = newValues.stepCount
        context.walkingRunningDistanceKilometers = newValues.walkingRunningDistanceKilometers
        context.activeEnergyKilocalories = newValues.activeEnergyKilocalories
        context.cycleDay = cycleDay
        context.phaseRaw = phase.rawValue
        context.updatedAt = Date()
        return true
    }

    nonisolated private func mergeIntervals(_ intervals: [(start: Date, end: Date)]) -> [(start: Date, end: Date)] {
        var merged: [(start: Date, end: Date)] = []

        for interval in intervals {
            if let last = merged.last, interval.start <= last.end {
                merged[merged.count - 1] = (last.start, max(last.end, interval.end))
            } else {
                merged.append(interval)
            }
        }

        return merged
    }

    nonisolated private func shiftedClockMinutes(for date: Date, calendar: Calendar) -> Double {
        let components = calendar.dateComponents([.hour, .minute], from: date)
        let totalMinutes = Double((components.hour ?? 0) * 60 + (components.minute ?? 0))
        return totalMinutes < 720 ? totalMinutes + 1440 : totalMinutes
    }

    nonisolated private func median(of values: [Double]) -> Double {
        let sortedValues = values.sorted()
        let middle = sortedValues.count / 2
        if sortedValues.count.isMultiple(of: 2) {
            return (sortedValues[middle - 1] + sortedValues[middle]) / 2
        }
        return sortedValues[middle]
    }

    private func cervicalMucusDescription(for healthKitValue: Int) -> String? {
        guard let quality = HKCategoryValueCervicalMucusQuality(rawValue: healthKitValue) else {
            return nil
        }

        switch quality {
        case .dry:
            return String(localized: "settings.importPreview.cervicalMucusDry")
        case .sticky:
            return String(localized: "settings.importPreview.cervicalMucusSticky")
        case .creamy:
            return String(localized: "settings.importPreview.cervicalMucusCreamy")
        case .watery:
            return String(localized: "settings.importPreview.cervicalMucusWatery")
        case .eggWhite:
            return String(localized: "settings.importPreview.cervicalMucusEggWhite")
        @unknown default:
            return String(localized: "settings.importPreview.cervicalMucusRecorded")
        }
    }

    private func detailsToImport(from importedDetails: [String], existingNotes: String?) -> [String] {
        importedDetails.filter { detail in
            guard let existingNotes else {
                return true
            }

            return existingNotes.localizedCaseInsensitiveContains(detail) == false
        }
    }

    private func mergeImportedDetails(_ details: [String], into existingNotes: String?) -> String? {
        let additions = detailsToImport(from: details, existingNotes: existingNotes)
        let currentNotes = existingNotes?.trimmingCharacters(in: .whitespacesAndNewlines)

        guard additions.isEmpty == false else {
            return currentNotes?.isEmpty == true ? nil : currentNotes
        }

        let rawSegments: [String?] = [currentNotes, additions.joined(separator: " • ")]
        let segments = rawSegments.compactMap { note -> String? in
            guard let note else {
                return nil
            }

            let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }

        return segments.joined(separator: " • ")
    }

    // MARK: - Workout Enrichment

    /// Fetches the most recent HK workout and sets `pendingWorkoutEnrichment` if it's newer
    /// than the last known workout. Called from the background observer on MainActor.
    private func checkForNewWorkout() async {
        let lastKnown = UserDefaults.standard.object(forKey: lastKnownWorkoutDateKey) as? Date ?? .distantPast
        guard let latest = await fetchLatestHKWorkout() else { return }
        guard latest.endDate > lastKnown else { return }

        UserDefaults.standard.set(latest.endDate, forKey: lastKnownWorkoutDateKey)

        let effortScore = await fetchWorkoutEffortScore(for: latest)
        pendingWorkoutEnrichment = PendingWorkoutEnrichment(
            id: latest.uuid,
            workoutType: latest.workoutActivityType.displayName,
            durationSeconds: latest.duration,
            activeEnergyKcal: activeEnergy(for: latest),
            suggestedRPE: effortScore,
            date: latest.startDate
        )
    }

    private func fetchLatestHKWorkout() async -> HKWorkout? {
        await withCheckedContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let query = HKSampleQuery(
                sampleType: workoutType,
                predicate: nil,
                limit: 1,
                sortDescriptors: [sort]
            ) { _, samples, _ in
                continuation.resume(returning: (samples as? [HKWorkout])?.first)
            }
            store.execute(query)
        }
    }

    private func fetchWorkoutEffortScore(for workout: HKWorkout) async -> Int? {
        let predicate = HKQuery.predicateForSamples(withStart: workout.startDate, end: workout.endDate)
        if let score = await fetchWorkoutEffortScore(
            sampleType: workoutEffortScoreType,
            predicate: predicate,
            workoutID: workout.uuid.uuidString,
            source: "direkt"
        ) {
            return score
        }

        return await fetchWorkoutEffortScore(
            sampleType: estimatedWorkoutEffortScoreType,
            predicate: predicate,
            workoutID: workout.uuid.uuidString,
            source: "geschaetzt"
        )
    }

    private func fetchWorkoutEffortScore(
        sampleType: HKQuantityType?,
        predicate: NSPredicate,
        workoutID: String,
        source: String
    ) async -> Int? {
        guard let sampleType else {
            return nil
        }

        let effortUnit = HKUnit.appleEffortScore()
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: sampleType,
                predicate: predicate,
                limit: 1,
                sortDescriptors: nil
            ) { _, samples, error in
                if error != nil {
                    PredictionDebug.event(
                        "healthkit.workoutEffort.failed",
                        metadata: [
                            "workoutId": workoutID,
                            "quelle": source,
                        ],
                        logger: PredictionLog.health,
                        level: .error
                    )
                }
                if let sample = (samples as? [HKQuantitySample])?.first {
                    let value = sample.quantity.doubleValue(for: effortUnit)
                    continuation.resume(returning: Int(value.rounded()))
                } else {
                    continuation.resume(returning: nil)
                }
            }
            self.store.execute(query)
        }
    }

    private func fetchWorkoutEffortScores(for workouts: [HKWorkout]) async -> [String: Int] {
        guard workouts.isEmpty == false else {
            return [:]
        }

        var scoresByWorkoutID: [String: Int] = [:]
        for workout in workouts {
            if let score = await fetchWorkoutEffortScore(for: workout) {
                scoresByWorkoutID[workout.uuid.uuidString] = score
            }
        }

        PredictionDebug.event(
            "healthkit.workoutEffort.lookup",
            metadata: [
                "angefragt": "\(workouts.count)",
                "gefunden": "\(scoresByWorkoutID.count)",
            ],
            logger: PredictionLog.health,
            level: scoresByWorkoutID.isEmpty ? .notice : .info
        )

        return scoresByWorkoutID
    }
}

private struct ImportedHealthDay {
    let date: Date
    var flow: FlowIntensity? = nil
    var details: [String] = []

    mutating func apply(flow: FlowIntensity) {
        self.flow = strongerFlow(current: self.flow, incoming: flow)
    }

    mutating func add(detail: String) {
        guard details.contains(detail) == false else {
            return
        }

        details.append(detail)
    }

    private func strongerFlow(current: FlowIntensity?, incoming: FlowIntensity) -> FlowIntensity {
        guard let current else {
            return incoming
        }

        return flowPriority(incoming) > flowPriority(current) ? incoming : current
    }

    private func flowPriority(_ flow: FlowIntensity) -> Int {
        switch flow {
        case .spotting:
            0
        case .light:
            1
        case .medium:
            2
        case .heavy:
            3
        case .veryHeavy:
            4
        }
    }
}

private extension HKWorkoutActivityType {
    var displayName: String {
        switch self {
        case .running:
            return "Running"
        case .walking:
            return "Walking"
        case .hiking:
            return "Hiking"
        case .cycling:
            return "Cycling"
        case .swimming:
            return "Swimming"
        case .traditionalStrengthTraining:
            return "Strength Training"
        case .functionalStrengthTraining:
            return "Functional Strength"
        case .highIntensityIntervalTraining:
            return "HIIT"
        case .mixedCardio:
            return "Mixed Cardio"
        case .elliptical:
            return "Elliptical"
        case .rowing:
            return "Rowing"
        case .stairClimbing:
            return "Stair Climbing"
        case .yoga:
            return "Yoga"
        case .pilates:
            return "Pilates"
        default:
            return "Other"
        }
    }
}

private extension FlowIntensity {
    init?(healthKitValue: Int) {
        guard let bleedingValue = HKCategoryValueVaginalBleeding(rawValue: healthKitValue) else {
            return nil
        }

        switch bleedingValue {
        case .none:
            return nil
        case .unspecified:
            self = .spotting
        case .light:
            self = .light
        case .medium:
            self = .medium
        case .heavy:
            self = .heavy
        @unknown default:
            return nil
        }
    }

    var healthKitValue: Int {
        switch self {
        case .spotting:
            return HKCategoryValueVaginalBleeding.unspecified.rawValue
        case .light:
            return HKCategoryValueVaginalBleeding.light.rawValue
        case .medium:
            return HKCategoryValueVaginalBleeding.medium.rawValue
        case .heavy, .veryHeavy:
            return HKCategoryValueVaginalBleeding.heavy.rawValue
        }
    }
}

private struct DailySleepContext {
    let date: Date
    let sleepDurationHours: Double
    let sleepStartDate: Date
    let wakeUpDate: Date
    var sleepConsistencyScore: Double? = nil
    var sleepScheduleVarianceMinutes: Double? = nil
    var deepSleepMinutes: Double? = nil
    var remSleepMinutes: Double? = nil
}

private struct DailyHealthContextValues: Equatable {
    let sleepDurationHours: Double?
    let sleepStartDate: Date?
    let wakeUpDate: Date?
    let sleepConsistencyScore: Double?
    let sleepScheduleVarianceMinutes: Double?
    let deepSleepMinutes: Double?
    let remSleepMinutes: Double?
    let breathingRateDuringSleep: Double?
    let restingHeartRate: Double?
    let heartRateVariability: Double?
    let temperatureMeasurementCelsius: Double?
    let stepCount: Double?
    let walkingRunningDistanceKilometers: Double?
    let activeEnergyKilocalories: Double?
    let cycleDay: Int
    let phaseRaw: String

    init(
        sleepDurationHours: Double?,
        sleepStartDate: Date?,
        wakeUpDate: Date?,
        sleepConsistencyScore: Double?,
        sleepScheduleVarianceMinutes: Double?,
        deepSleepMinutes: Double?,
        remSleepMinutes: Double?,
        breathingRateDuringSleep: Double?,
        restingHeartRate: Double?,
        heartRateVariability: Double?,
        temperatureMeasurementCelsius: Double?,
        stepCount: Double?,
        walkingRunningDistanceKilometers: Double?,
        activeEnergyKilocalories: Double?,
        cycleDay: Int,
        phaseRaw: String
    ) {
        self.sleepDurationHours = sleepDurationHours
        self.sleepStartDate = sleepStartDate
        self.wakeUpDate = wakeUpDate
        self.sleepConsistencyScore = sleepConsistencyScore
        self.sleepScheduleVarianceMinutes = sleepScheduleVarianceMinutes
        self.deepSleepMinutes = deepSleepMinutes
        self.remSleepMinutes = remSleepMinutes
        self.breathingRateDuringSleep = breathingRateDuringSleep
        self.restingHeartRate = restingHeartRate
        self.heartRateVariability = heartRateVariability
        self.temperatureMeasurementCelsius = temperatureMeasurementCelsius
        self.stepCount = stepCount
        self.walkingRunningDistanceKilometers = walkingRunningDistanceKilometers
        self.activeEnergyKilocalories = activeEnergyKilocalories
        self.cycleDay = cycleDay
        self.phaseRaw = phaseRaw
    }

    init(from context: DailyHealthContext) {
        self.init(
            sleepDurationHours: context.sleepDurationHours,
            sleepStartDate: context.sleepStartDate,
            wakeUpDate: context.wakeUpDate,
            sleepConsistencyScore: context.sleepConsistencyScore,
            sleepScheduleVarianceMinutes: context.sleepScheduleVarianceMinutes,
            deepSleepMinutes: context.deepSleepMinutes,
            remSleepMinutes: context.remSleepMinutes,
            breathingRateDuringSleep: context.breathingRateDuringSleep,
            restingHeartRate: context.restingHeartRate,
            heartRateVariability: context.heartRateVariability,
            temperatureMeasurementCelsius: context.temperatureMeasurementCelsius,
            stepCount: context.stepCount,
            walkingRunningDistanceKilometers: context.walkingRunningDistanceKilometers,
            activeEnergyKilocalories: context.activeEnergyKilocalories,
            cycleDay: context.cycleDay ?? 0,
            phaseRaw: context.phaseRaw ?? ""
        )
    }
}

private extension Calendar {
    func dayRange(from startDate: Date, through endDate: Date) -> [Date] {
        let normalizedStartDate = startOfDay(for: startDate)
        let normalizedEndDate = startOfDay(for: endDate)
        guard normalizedStartDate <= normalizedEndDate else {
            return []
        }

        var dates: [Date] = []
        var currentDate = normalizedStartDate

        while currentDate <= normalizedEndDate {
            dates.append(currentDate)
            currentDate = date(byAdding: .day, value: 1, to: currentDate) ?? normalizedEndDate.addingTimeInterval(1)
        }

        return dates
    }
}
