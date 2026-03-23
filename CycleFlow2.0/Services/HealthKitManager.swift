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

    private let store = HKHealthStore()
    private let menstrualFlowType = HKObjectType.categoryType(forIdentifier: .menstrualFlow)
    private let intermenstrualBleedingType = HKObjectType.categoryType(forIdentifier: .intermenstrualBleeding)
    private let cervicalMucusType = HKObjectType.categoryType(forIdentifier: .cervicalMucusQuality)
    private let sleepAnalysisType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis)
    private let wristTemperatureType = HKQuantityType.quantityType(forIdentifier: .appleSleepingWristTemperature)
    private let bodyTemperatureType = HKQuantityType.quantityType(forIdentifier: .bodyTemperature)
    private let restingHeartRateType = HKQuantityType.quantityType(forIdentifier: .restingHeartRate)
    private let heartRateVariabilityType = HKQuantityType.quantityType(forIdentifier: .heartRateVariabilitySDNN)
    private let heartRateType = HKQuantityType.quantityType(forIdentifier: .heartRate)
    private let activeEnergyType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned)
    private let bodyMassType = HKQuantityType.quantityType(forIdentifier: .bodyMass)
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
    var pendingWorkoutEnrichment: PendingWorkoutEnrichment? = nil
    private let lastKnownWorkoutDateKey = "cycleflow.lastKnownWorkoutDate"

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

            guard authorizationState == .unknown else {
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
                    restingHeartRateType,
                    heartRateVariabilityType,
                    activeEnergyType,
                    heartRateType,
                    bodyMassType,
                    workoutType,
                ]
                .compactMap { $0 }
            )
            let writeTypes: Set<HKSampleType> = [menstrualFlowType]

            do {
                try await store.requestAuthorization(toShare: writeTypes, read: readTypes)
                refreshAuthorizationState()
                PredictionDebug.event(
                    "healthkit.authorization.requested",
                    metadata: [
                        "state": authorizationStateLabel,
                    ],
                    logger: PredictionLog.health,
                    level: .info
                )
            } catch {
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

        // Enable background delivery — persists across launches, safe to call repeatedly
        store.enableBackgroundDelivery(for: workoutType, frequency: .immediate) { _, _ in }
        if let bodyMassType {
            store.enableBackgroundDelivery(for: bodyMassType, frequency: .hourly) { _, _ in }
        }

        // Stop any previous query before re-registering
        if let existing = workoutObserverQuery {
            store.stop(existing)
            workoutObserverQuery = nil
        }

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
            let calculator = CycleCalculator()
            let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
            let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
            var importedCount = 0

            for workout in workouts {
                let workoutID = workout.uuid.uuidString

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
                    healthKitUUID: workoutID
                )

                modelContext.insert(entry)
                importedCount += 1
            }

            try? modelContext.save()
            PredictionDebug.event(
                "import.completed",
                metadata: [
                    "source": "healthkit_workouts",
                    "count": "\(importedCount)",
                    "fetched": "\(workouts.count)",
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
        async let temperatureMetrics = temperatureMetrics(settings: settings, records: records)

        let resolvedTemperature = await temperatureMetrics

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
            HKCategoryValueSleepAnalysis.asleep.rawValue,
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

        return workout.totalEnergyBurned?.doubleValue(for: .kilocalorie())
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
        guard let effortType = HKQuantityType.quantityType(forIdentifier: .workoutEffortScore) else { return nil }
        let predicate = HKQuery.predicateForSamples(withStart: workout.startDate, end: workout.endDate)
        return await withCheckedContinuation { continuation in
            let query = HKSampleQuery(
                sampleType: effortType,
                predicate: predicate,
                limit: 1,
                sortDescriptors: nil
            ) { _, samples, _ in
                if let sample = (samples as? [HKQuantitySample])?.first {
                    let value = sample.quantity.doubleValue(for: .count())
                    continuation.resume(returning: Int(value.rounded()))
                } else {
                    continuation.resume(returning: nil)
                }
            }
            self.store.execute(query)
        }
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
