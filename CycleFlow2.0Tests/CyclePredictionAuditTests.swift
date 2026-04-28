import Foundation
import SwiftData
import Testing
@testable import CycleFlow

@Suite("Cycle Prediction Audit - Validation")
struct CyclePredictionValidationTests {
    private let calculator = CycleCalculator()

    @Test("adaptive cycle length falls back when observed history is missing or malformed")
    func adaptiveCycleLengthFallsBackForMissingOrMalformedHistory() {
        let records = [
            makeRecord(length: nil, startDate: makeDate(year: 2026, month: 1, day: 1)),
            makeRecord(length: 0, startDate: makeDate(year: 2026, month: 2, day: 1)),
            makeRecord(length: 20, startDate: makeDate(year: 2026, month: 3, day: 1)),
            makeRecord(length: 46, startDate: makeDate(year: 2026, month: 4, day: 1)),
        ]

        #expect(calculator.adaptiveCycleLength(from: records) == 29)
    }

    @Test("effective cycle length rejects invalid manual values before downstream use")
    func effectiveCycleLengthRejectsInvalidManualValues() {
        let fallbackRecords = [makeRecord(length: 30, startDate: makeDate(year: 2026, month: 2, day: 1))]

        for invalid in [0, -1, 20, 46] {
            let automaticSettings = makeSettings(
                manualCycleLength: invalid,
                manualPeriodDuration: 5,
                lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 1)
            )
            automaticSettings.calculationMode = .automatic

            #expect(
                calculator.effectiveCycleLength(settings: automaticSettings, records: []) == 29,
                "automatic mode should fall back for invalid cycle length \(invalid)"
            )

            let manualSettings = makeSettings(
                manualCycleLength: invalid,
                manualPeriodDuration: 5,
                lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 1)
            )
            manualSettings.calculationMode = .manual

            #expect(
                calculator.effectiveCycleLength(settings: manualSettings, records: fallbackRecords) == 30,
                "manual mode should ignore invalid cycle length \(invalid) in favor of observed history"
            )
        }
    }

    @Test("effective period duration rejects invalid fallback values")
    func effectivePeriodDurationRejectsInvalidFallbackValues() {
        let validHistory = [makeRecord(length: 30, startDate: makeDate(year: 2026, month: 2, day: 1), periodDuration: 6)]

        for invalid in [0, 15, 20] {
            let automaticSettings = makeSettings(
                manualCycleLength: 28,
                manualPeriodDuration: invalid,
                lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 1)
            )
            automaticSettings.calculationMode = .automatic

            #expect(
                calculator.effectivePeriodDuration(settings: automaticSettings, records: []) == 5,
                "automatic mode should fall back for invalid period duration \(invalid)"
            )

            let manualSettings = makeSettings(
                manualCycleLength: 28,
                manualPeriodDuration: invalid,
                lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 1)
            )
            manualSettings.calculationMode = .manual

            #expect(
                calculator.effectivePeriodDuration(settings: manualSettings, records: validHistory) == 6,
                "manual mode should ignore invalid period duration \(invalid) in favor of observed history"
            )
        }

        let malformedRecordSettings = makeSettings(
            manualCycleLength: 28,
            manualPeriodDuration: nil,
            lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 1)
        )

        #expect(
            calculator.effectivePeriodDuration(
                settings: malformedRecordSettings,
                records: [makeRecord(length: 30, startDate: makeDate(year: 2026, month: 2, day: 1), periodDuration: 20)]
            ) == 5,
            "record-derived period durations outside 1...14 should not leak into predictions"
        )
    }

    @MainActor
    @Test("future anchors clamp instead of masquerading as a late-cycle day")
    func futureAnchorsClampToSafeCycleDay() {
        let today = Calendar.current.startOfDay(for: .now)
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: today)!

        let cycleDay = calculator.cycleDay(
            from: tomorrow,
            cycleLength: 28,
            referenceDate: today
        )

        #expect(cycleDay == 1)

        let settings = makeSettings(
            manualCycleLength: 28,
            manualPeriodDuration: 5,
            lastPeriodStartDate: tomorrow
        )

        let forecast = calculator.forecast(
            settings: settings,
            cycleLength: 28,
            periodDuration: 5,
            days: 3
        )

        #expect(forecast.first?.cycleDay == 1)
    }

    @MainActor
    @Test("forecast keeps exactly one period-start and one ovulation marker per full cycle")
    func forecastKeepsExactlyOneMarkerPerCycle() {
        let today = Calendar.current.startOfDay(for: .now)
        let settings = makeSettings(
            manualCycleLength: 28,
            manualPeriodDuration: 5,
            lastPeriodStartDate: today
        )

        let forecast = calculator.forecast(
            settings: settings,
            cycleLength: 28,
            periodDuration: 5,
            days: 56
        )

        #expect(forecast.count == 56)
        #expect(forecast.filter(\.isPredictedPeriodStart).count == 2)
        #expect(forecast.filter(\.isPredictedOvulation).count == 2)
    }
}

@Suite("Cycle Prediction Audit - Phase Boundaries")
struct CyclePredictionPhaseBoundaryTests {
    private let calculator = CycleCalculator()

    @Test("phase boundaries stay consistent across supported cycle lengths", arguments: PhaseBoundaryCase.allCases)
    fileprivate func phaseBoundariesStayConsistent(testCase: PhaseBoundaryCase) {
        let phase = calculator.phase(
            cycleDay: testCase.cycleDay,
            periodDuration: testCase.periodDuration,
            cycleLength: testCase.cycleLength
        )

        #expect(
            phase == testCase.expected,
            "expected \(testCase.expected.rawValue) for cycle \(testCase.cycleLength), period \(testCase.periodDuration), day \(testCase.cycleDay)"
        )
    }
}

@Suite("Cycle Prediction Audit - Confidence")
struct CyclePredictionConfidenceTests {
    private let calculator = CycleCalculator()

    @Test("confidence moves to medium at an exact standard deviation of three")
    func confidenceMovesToMediumAtExactThree() {
        let records = [
            makeRecord(length: 25, startDate: makeDate(year: 2026, month: 1, day: 1)),
            makeRecord(length: 25, startDate: makeDate(year: 2026, month: 2, day: 1)),
            makeRecord(length: 31, startDate: makeDate(year: 2026, month: 3, day: 1)),
            makeRecord(length: 31, startDate: makeDate(year: 2026, month: 4, day: 1)),
        ]

        #expect(calculator.confidence(from: records) == .medium)
    }

    @Test("confidence stays low at an exact standard deviation of six")
    func confidenceStaysLowAtExactSix() {
        let records = [
            makeRecord(length: 22, startDate: makeDate(year: 2026, month: 1, day: 1)),
            makeRecord(length: 22, startDate: makeDate(year: 2026, month: 2, day: 1)),
            makeRecord(length: 34, startDate: makeDate(year: 2026, month: 3, day: 1)),
            makeRecord(length: 34, startDate: makeDate(year: 2026, month: 4, day: 1)),
        ]

        #expect(calculator.confidence(from: records) == .low)
    }

    @Test("seed records and malformed lengths do not inflate confidence")
    func seedRecordsAndMalformedLengthsDoNotInflateConfidence() {
        let records = [
            makeRecord(length: 28, startDate: makeDate(year: 2026, month: 1, day: 1)),
            makeRecord(length: 29, startDate: makeDate(year: 2026, month: 2, day: 1)),
            makeRecord(length: 28, startDate: makeDate(year: 2025, month: 11, day: 1), source: "seed"),
            makeRecord(length: 28, startDate: makeDate(year: 2025, month: 12, day: 1), source: "seed"),
            makeRecord(length: 0, startDate: makeDate(year: 2026, month: 3, day: 1)),
            makeRecord(length: 60, startDate: makeDate(year: 2026, month: 4, day: 1)),
        ]

        #expect(calculator.confidence(from: records) == .low)
    }

    @Test("three stable cycles are not enough to claim high confidence")
    func threeStableCyclesAreNotEnoughForHighConfidence() {
        let records = [
            makeRecord(length: 28, startDate: makeDate(year: 2026, month: 1, day: 1)),
            makeRecord(length: 28, startDate: makeDate(year: 2026, month: 2, day: 1)),
            makeRecord(length: 29, startDate: makeDate(year: 2026, month: 3, day: 1)),
        ]

        #expect(calculator.confidence(from: records) != .high)
    }
}

@Suite("Cycle Prediction Audit - Adaptive Forecasting")
@MainActor
struct CyclePredictionAdaptiveForecastingTests {
    private let calculator = CycleCalculator()

    @Test("future forecasts mean-revert instead of repeating the latest late-cycle shift forever")
    func futureForecastsMeanRevertAfterALateCycle() throws {
        let starts = [
            makeDate(year: 2026, month: 1, day: 1),
            makeDate(year: 2026, month: 1, day: 30),
            makeDate(year: 2026, month: 2, day: 28),
            makeDate(year: 2026, month: 4, day: 2),
        ]
        let settings = makeSettings(lastPeriodStartDate: starts[3])
        let records = makeRecords(from: starts)

        let baseLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let cycles = calculator.predictedCycles(settings: settings, records: records, count: 4)

        #expect(cycles.count == 4)
        #expect(cycles[0].cycleLength > baseLength)
        #expect(abs(cycles[3].cycleLength - baseLength) < abs(cycles[0].cycleLength - baseLength))
        #expect(Set(cycles.map(\.cycleLength)).count > 1)
    }

    @Test("next-period replay adapts later than the rigid average after a late trend")
    func nextPeriodReplayAdaptsLaterThanRigidAverage() throws {
        let starts = [
            makeDate(year: 2026, month: 1, day: 1),
            makeDate(year: 2026, month: 1, day: 30),
            makeDate(year: 2026, month: 2, day: 28),
            makeDate(year: 2026, month: 4, day: 2),
            makeDate(year: 2026, month: 5, day: 4),
        ]
        let anchorIndex = 3
        let settings = makeSettings(lastPeriodStartDate: starts[anchorIndex])
        let records = makeRecords(from: Array(starts.prefix(anchorIndex + 1)))
        let prediction = try #require(
            calculator.nextPeriodWindow(
                settings: settings,
                records: records,
                referenceDate: starts[anchorIndex]
            )
        )
        let actualNextStart = starts[anchorIndex + 1]
        let rigidNextStart = try #require(rigidAverageNextStart(
            calculator: calculator,
            settings: settings,
            records: records
        ))

        #expect(dayDistance(prediction.centerDate, actualNextStart) <= dayDistance(rigidNextStart, actualNextStart))
        #expect(prediction.centerDate > rigidNextStart)
        #expect(prediction.contains(actualNextStart))
    }

    @Test("next-period replay adapts earlier than the rigid average after a shorter recent cycle")
    func nextPeriodReplayAdaptsEarlierThanRigidAverage() throws {
        let starts = [
            makeDate(year: 2026, month: 1, day: 1),
            makeDate(year: 2026, month: 2, day: 1),
            makeDate(year: 2026, month: 3, day: 4),
            makeDate(year: 2026, month: 4, day: 1),
            makeDate(year: 2026, month: 4, day: 29),
        ]
        let anchorIndex = 3
        let settings = makeSettings(lastPeriodStartDate: starts[anchorIndex])
        let records = makeRecords(from: Array(starts.prefix(anchorIndex + 1)))
        let prediction = try #require(
            calculator.nextPeriodWindow(
                settings: settings,
                records: records,
                referenceDate: starts[anchorIndex]
            )
        )
        let actualNextStart = starts[anchorIndex + 1]
        let rigidNextStart = try #require(rigidAverageNextStart(
            calculator: calculator,
            settings: settings,
            records: records
        ))

        #expect(dayDistance(prediction.centerDate, actualNextStart) <= dayDistance(rigidNextStart, actualNextStart))
        #expect(prediction.centerDate < rigidNextStart)
        #expect(prediction.contains(actualNextStart))
    }

    @Test("prediction windows widen with irregular history and longer horizons")
    func predictionWindowsWidenWithVariabilityAndHorizon() throws {
        let stableSettings = makeSettings(lastPeriodStartDate: makeDate(year: 2026, month: 4, day: 27))
        let irregularSettings = makeSettings(lastPeriodStartDate: makeDate(year: 2026, month: 4, day: 27))
        let stableRecords = [
            makeRecord(length: 29, startDate: makeDate(year: 2026, month: 1, day: 1)),
            makeRecord(length: 29, startDate: makeDate(year: 2026, month: 1, day: 30)),
            makeRecord(length: 29, startDate: makeDate(year: 2026, month: 2, day: 28)),
            makeRecord(length: 29, startDate: makeDate(year: 2026, month: 3, day: 29)),
        ]
        let irregularRecords = [
            makeRecord(length: 24, startDate: makeDate(year: 2026, month: 1, day: 1)),
            makeRecord(length: 35, startDate: makeDate(year: 2026, month: 1, day: 25)),
            makeRecord(length: 27, startDate: makeDate(year: 2026, month: 3, day: 1)),
            makeRecord(length: 34, startDate: makeDate(year: 2026, month: 3, day: 28)),
        ]

        let stableNextWindow = try #require(calculator.nextPeriodWindow(settings: stableSettings, records: stableRecords))
        let irregularNextWindow = try #require(calculator.nextPeriodWindow(settings: irregularSettings, records: irregularRecords))
        let stableFutureWindow = try #require(calculator.predictedCycles(settings: stableSettings, records: stableRecords, count: 4).last?.periodWindow)
        let irregularOvulationWindow = try #require(calculator.nextOvulationWindow(settings: irregularSettings, records: irregularRecords))

        #expect(irregularNextWindow.halfWidthDays > stableNextWindow.halfWidthDays)
        #expect(stableFutureWindow.halfWidthDays > stableNextWindow.halfWidthDays)
        #expect(irregularOvulationWindow.halfWidthDays >= irregularNextWindow.halfWidthDays)
    }

    @Test("replay windows keep gently changing future starts inside the predicted range")
    func replayWindowsContainGentlyChangingHistory() throws {
        let starts = [
            makeDate(year: 2026, month: 1, day: 1),
            makeDate(year: 2026, month: 1, day: 30),
            makeDate(year: 2026, month: 2, day: 28),
            makeDate(year: 2026, month: 4, day: 2),
            makeDate(year: 2026, month: 5, day: 4),
            makeDate(year: 2026, month: 6, day: 5),
        ]

        for anchorIndex in 3...4 {
            let settings = makeSettings(lastPeriodStartDate: starts[anchorIndex])
            let records = makeRecords(from: Array(starts.prefix(anchorIndex + 1)))
            let prediction = try #require(
                calculator.nextPeriodWindow(
                    settings: settings,
                    records: records,
                    referenceDate: starts[anchorIndex]
                )
            )

            #expect(
                prediction.contains(starts[anchorIndex + 1]),
                "expected \(starts[anchorIndex + 1]) to stay within the predicted window after replay step \(anchorIndex)"
            )
        }
    }

    @Test("ovulation timing moves with the adaptive current-cycle prediction")
    func ovulationTimingMovesWithAdaptiveCurrentCyclePrediction() throws {
        let starts = [
            makeDate(year: 2026, month: 1, day: 1),
            makeDate(year: 2026, month: 1, day: 30),
            makeDate(year: 2026, month: 2, day: 28),
            makeDate(year: 2026, month: 4, day: 2),
        ]
        let settings = makeSettings(lastPeriodStartDate: starts[3])
        let records = makeRecords(from: starts)
        let adaptiveOvulationWindow = try #require(
            calculator.nextOvulationWindow(
                settings: settings,
                records: records,
                referenceDate: starts[3]
            )
        )
        let rigidCycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let rigidOvulationCenter = Calendar.current.date(
            byAdding: .day,
            value: calculator.predictedOvulationDay(for: rigidCycleLength) - 1,
            to: starts[3]
        )
        let requiredRigidOvulationCenter = try #require(rigidOvulationCenter)

        #expect(adaptiveOvulationWindow.centerDate > requiredRigidOvulationCenter)
    }
}

@Suite("Cycle Prediction Audit - Reconciliation")
struct CyclePredictionReconciliationTests {
    @MainActor
    @Test("saving within two days extends the current period record")
    func savingWithinTwoDaysExtendsTheCurrentPeriodRecord() async throws {
        let harness = try TestStore()
        let viewModel = TodayViewModel()
        let healthKitManager = HealthKitManager()
        let start = makeDate(year: 2026, month: 3, day: 1)
        let followUp = makeDate(year: 2026, month: 3, day: 3)
        let settings = makeSettings(
            manualCycleLength: 28,
            manualPeriodDuration: 5,
            lastPeriodStartDate: start
        )

        try await harness.savePeriod(
            on: start,
            using: viewModel,
            settings: settings,
            healthKitManager: healthKitManager
        )
        try await harness.savePeriod(
            on: followUp,
            using: viewModel,
            settings: settings,
            healthKitManager: healthKitManager
        )

        let records = try harness.records()
        let record = try #require(records.first)

        #expect(records.count == 1)
        #expect(isSameDay(record.startDate, start))
        #expect(isSameDay(record.endDate, followUp))
        #expect(record.periodDuration == 3)
    }

    @MainActor
    @Test("saving twenty-one days later starts a new cycle record")
    func savingTwentyOneDaysLaterStartsANewCycleRecord() async throws {
        let harness = try TestStore()
        let viewModel = TodayViewModel()
        let healthKitManager = HealthKitManager()
        let start = makeDate(year: 2026, month: 3, day: 1)
        let nextStart = makeDate(year: 2026, month: 3, day: 22)
        let settings = makeSettings(
            manualCycleLength: 28,
            manualPeriodDuration: 5,
            lastPeriodStartDate: start
        )

        try await harness.savePeriod(
            on: start,
            using: viewModel,
            settings: settings,
            healthKitManager: healthKitManager
        )
        try await harness.savePeriod(
            on: nextStart,
            using: viewModel,
            settings: settings,
            healthKitManager: healthKitManager
        )

        let records = try harness.records()
        let firstRecord = try #require(records.first)
        let lastRecord = try #require(records.last)

        #expect(records.count == 2)
        #expect(firstRecord.calculatedLength == 21)
        #expect(isSameDay(lastRecord.startDate, nextStart))
        #expect(isSameDay(settings.lastPeriodStartDate, nextStart))
    }

    @MainActor
    @Test("saving twenty days later does not stretch a single record into a 21-day period")
    func savingTwentyDaysLaterDoesNotStretchASingleRecordIntoAThreeWeekPeriod() async throws {
        let harness = try TestStore()
        let viewModel = TodayViewModel()
        let healthKitManager = HealthKitManager()
        let start = makeDate(year: 2026, month: 3, day: 1)
        let suspiciousStart = makeDate(year: 2026, month: 3, day: 21)
        let settings = makeSettings(
            manualCycleLength: 28,
            manualPeriodDuration: 5,
            lastPeriodStartDate: start
        )

        try await harness.savePeriod(
            on: start,
            using: viewModel,
            settings: settings,
            healthKitManager: healthKitManager
        )
        try await harness.savePeriod(
            on: suspiciousStart,
            using: viewModel,
            settings: settings,
            healthKitManager: healthKitManager
        )

        let records = try harness.records()

        #expect(records.count == 2)
        #expect(records.allSatisfy { $0.periodDuration <= 14 })
        #expect(isSameDay(settings.lastPeriodStartDate, suspiciousStart))
    }

    @MainActor
    @Test("saving the same day twice merges instead of inserting duplicate entries")
    func savingTheSameDayTwiceMergesInsteadOfCreatingDuplicates() async throws {
        let harness = try TestStore()
        let viewModel = TodayViewModel()
        let healthKitManager = HealthKitManager()
        let start = makeDate(year: 2026, month: 3, day: 1)
        let settings = makeSettings(
            manualCycleLength: 28,
            manualPeriodDuration: 5,
            lastPeriodStartDate: start
        )

        try await harness.savePeriod(
            on: start,
            using: viewModel,
            settings: settings,
            healthKitManager: healthKitManager
        )
        try await harness.savePeriod(
            on: start,
            using: viewModel,
            settings: settings,
            healthKitManager: healthKitManager
        )

        let entries = try harness.entries()
        let records = try harness.records()

        #expect(entries.count == 1)
        #expect(records.count == 1)
        #expect(records.first?.periodDuration == 1)
    }
}

@Suite("Cycle Prediction Audit - Data Integrity")
struct CyclePredictionDataIntegrityTests {
    @Test("active settings prefer the newest completed profile")
    func activeSettingsPreferNewestCompletedProfile() {
        let olderCompleted = CycleSettings(createdAt: makeDate(year: 2026, month: 3, day: 17))
        olderCompleted.onboardingCompleted = true
        olderCompleted.manualCycleLength = 21
        olderCompleted.manualPeriodDuration = 6

        let newerPending = CycleSettings(createdAt: makeDate(year: 2026, month: 3, day: 18))
        newerPending.onboardingCompleted = false
        newerPending.manualCycleLength = 30

        let newerCompleted = CycleSettings(createdAt: makeDate(year: 2026, month: 3, day: 19))
        newerCompleted.onboardingCompleted = true
        newerCompleted.manualCycleLength = 29
        newerCompleted.manualPeriodDuration = 5

        let activeSettings = CycleSettings.active(in: [olderCompleted, newerPending, newerCompleted])

        #expect(activeSettings?.id == newerCompleted.id)
        #expect(activeSettings?.manualCycleLength == 29)
        #expect(activeSettings?.manualPeriodDuration == 5)
    }

    @MainActor
    @Test("bootstrap keeps one active settings row and removes seed placeholders when observed history exists")
    func bootstrapNormalizesSettingsAndRemovesSeedPlaceholders() throws {
        let harness = try TestStore()
        let viewModel = AppViewModel()

        let staleSettings = CycleSettings(
            manualCycleLength: 21,
            manualPeriodDuration: 6,
            lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 12),
            onboardingCompleted: true,
            createdAt: makeDate(year: 2026, month: 3, day: 17)
        )
        let activeSettings = CycleSettings(
            manualCycleLength: 29,
            manualPeriodDuration: 5,
            lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 12),
            onboardingCompleted: true,
            healthKitSyncEnabled: true,
            createdAt: makeDate(year: 2026, month: 3, day: 18)
        )
        let pendingSettings = CycleSettings(
            lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 3),
            onboardingCompleted: false,
            createdAt: makeDate(year: 2026, month: 3, day: 16)
        )
        staleSettings.notificationsEnabled = true

        harness.context.insert(staleSettings)
        harness.context.insert(activeSettings)
        harness.context.insert(pendingSettings)
        harness.context.insert(
            CycleRecord(
                startDate: makeDate(year: 2026, month: 2, day: 5),
                endDate: makeDate(year: 2026, month: 2, day: 10),
                calculatedLength: 30,
                periodDuration: 6,
                source: "clue_import"
            )
        )
        harness.context.insert(
            CycleRecord(
                startDate: makeDate(year: 2026, month: 3, day: 11),
                endDate: makeDate(year: 2026, month: 3, day: 17),
                periodDuration: 7,
                source: "seed"
            )
        )
        harness.context.insert(
            CycleRecord(
                startDate: makeDate(year: 2026, month: 3, day: 12),
                endDate: makeDate(year: 2026, month: 3, day: 17),
                periodDuration: 6,
                source: "seed"
            )
        )
        try harness.context.save()

        viewModel.bootstrapIfNeeded(
            settings: try harness.settings(),
            records: try harness.records(),
            modelContext: harness.context
        )

        let normalizedSettings = try harness.settings()
        let normalizedRecords = try harness.records()

        #expect(normalizedSettings.count == 1)
        #expect(normalizedSettings.first?.id == activeSettings.id)
        #expect(normalizedSettings.first?.manualCycleLength == 29)
        #expect(normalizedSettings.first?.manualPeriodDuration == 5)
        #expect(isSameDay(normalizedSettings.first?.lastPeriodStartDate, makeDate(year: 2026, month: 3, day: 12)))
        #expect(normalizedSettings.first?.healthKitSyncEnabled == true)
        #expect(normalizedSettings.first?.notificationsEnabled == false)
        #expect(normalizedRecords.contains(where: { $0.isSeed }) == false)
    }

    @MainActor
    @Test("bootstrap keeps a single seed aligned to the active settings when no observed history exists")
    func bootstrapKeepsSingleSeedAlignedWithoutObservedHistory() throws {
        let harness = try TestStore()
        let viewModel = AppViewModel()
        let settings = CycleSettings(
            manualCycleLength: 31,
            manualPeriodDuration: 6,
            lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 12),
            onboardingCompleted: true,
            createdAt: makeDate(year: 2026, month: 3, day: 18)
        )

        harness.context.insert(settings)
        harness.context.insert(
            CycleRecord(
                startDate: makeDate(year: 2026, month: 3, day: 10),
                endDate: makeDate(year: 2026, month: 3, day: 14),
                periodDuration: 5,
                source: "seed"
            )
        )
        harness.context.insert(
            CycleRecord(
                startDate: makeDate(year: 2026, month: 3, day: 12),
                endDate: makeDate(year: 2026, month: 3, day: 16),
                periodDuration: 5,
                source: "seed"
            )
        )
        try harness.context.save()

        viewModel.bootstrapIfNeeded(
            settings: try harness.settings(),
            records: try harness.records(),
            modelContext: harness.context
        )

        let normalizedRecords = try harness.records()
        let seedRecords = normalizedRecords.filter(\.isSeed)
        #expect(seedRecords.count == 1)
        let seed = try #require(seedRecords.first)

        #expect(normalizedRecords.count == 1)
        #expect(isSameDay(seed.startDate, makeDate(year: 2026, month: 3, day: 12)))
        #expect(isSameDay(seed.endDate, makeDate(year: 2026, month: 3, day: 17)))
        #expect(seed.periodDuration == 6)
    }

    @MainActor
    @Test("rebuild ground truth moves the anchor back after removing the latest period run")
    func rebuildGroundTruthMovesAnchorAfterRemovingLatestRun() throws {
        let harness = try TestStore()
        let reconciler = PeriodTrackingReconciler()
        let settings = makeSettings(lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 29))

        harness.context.insert(settings)
        for date in [
            makeDate(year: 2026, month: 3, day: 1),
            makeDate(year: 2026, month: 3, day: 2),
            makeDate(year: 2026, month: 3, day: 29),
            makeDate(year: 2026, month: 3, day: 30),
        ] {
            let entry = CycleEntry(date: date)
            entry.flow = .medium
            harness.context.insert(entry)
        }
        try harness.context.save()

        _ = reconciler.rebuildPredictionGroundTruth(
            settings: settings,
            modelContext: harness.context
        )
        try harness.context.save()

        for entry in try harness.entries() where isSameDay(entry.date, makeDate(year: 2026, month: 3, day: 29)) || isSameDay(entry.date, makeDate(year: 2026, month: 3, day: 30)) {
            harness.context.delete(entry)
        }
        try harness.context.save()

        _ = reconciler.rebuildPredictionGroundTruth(
            settings: settings,
            modelContext: harness.context
        )
        try harness.context.save()

        let records = try harness.records().filter { $0.isSeed == false }

        #expect(records.count == 1)
        #expect(isSameDay(records.first?.startDate, makeDate(year: 2026, month: 3, day: 1)))
        #expect(isSameDay(settings.lastPeriodStartDate, makeDate(year: 2026, month: 3, day: 1)))
    }
}

@Suite("Cycle Prediction Audit - Manual Calendar Corrections")
struct CyclePredictionManualCalendarCorrectionTests {
    @MainActor
    @Test("historical calendar add rebuilds the full cycle history instead of only appending forward")
    func historicalCalendarAddRebuildsFullCycleHistory() throws {
        let harness = try TestStore()
        let settings = makeSettings(lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 22))
        harness.context.insert(settings)
        try harness.context.save()

        _ = try harness.toggleCalendarPeriod(
            on: makeDate(year: 2026, month: 3, day: 22),
            settings: settings
        )
        _ = try harness.toggleCalendarPeriod(
            on: makeDate(year: 2026, month: 3, day: 1),
            settings: settings
        )

        let records = try harness.records().filter { $0.isSeed == false }
        let firstRecord = try #require(records.first)
        let lastRecord = try #require(records.last)

        #expect(records.count == 2)
        #expect(isSameDay(firstRecord.startDate, makeDate(year: 2026, month: 3, day: 1)))
        #expect(firstRecord.calculatedLength == 21)
        #expect(isSameDay(lastRecord.startDate, makeDate(year: 2026, month: 3, day: 22)))
        #expect(isSameDay(settings.lastPeriodStartDate, makeDate(year: 2026, month: 3, day: 22)))
    }

    @MainActor
    @Test("calendar deletion of the newest run rewinds the anchor through the same rebuild path")
    func deletingNewestCalendarRunRewindsAnchor() throws {
        let harness = try TestStore()
        let settings = makeSettings(lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 22))
        harness.context.insert(settings)
        try harness.context.save()

        _ = try harness.toggleCalendarPeriod(
            on: makeDate(year: 2026, month: 3, day: 1),
            settings: settings
        )
        _ = try harness.toggleCalendarPeriod(
            on: makeDate(year: 2026, month: 3, day: 22),
            settings: settings
        )
        _ = try harness.toggleCalendarPeriod(
            on: makeDate(year: 2026, month: 3, day: 22),
            settings: settings
        )

        let records = try harness.records().filter { $0.isSeed == false }
        #expect(records.count == 1)
        let remainingRecord = try #require(records.first)

        #expect(isSameDay(remainingRecord.startDate, makeDate(year: 2026, month: 3, day: 1)))
        #expect(isSameDay(settings.lastPeriodStartDate, makeDate(year: 2026, month: 3, day: 1)))
    }

    @MainActor
    @Test("deleting the last observed run falls back to the seeded anchor instead of keeping stale history")
    func deletingLastObservedRunFallsBackToSeedAnchor() throws {
        let harness = try TestStore()
        let seedAnchor = makeDate(year: 2026, month: 2, day: 1)
        let settings = CycleSettings(
            manualCycleLength: 29,
            manualPeriodDuration: 5,
            lastPeriodStartDate: seedAnchor,
            onboardingCompleted: true,
            createdAt: makeDate(year: 2026, month: 2, day: 1)
        )

        harness.context.insert(settings)
        harness.context.insert(
            CycleRecord(
                startDate: seedAnchor,
                endDate: makeDate(year: 2026, month: 2, day: 5),
                periodDuration: 5,
                source: "seed"
            )
        )
        try harness.context.save()

        _ = try harness.toggleCalendarPeriod(
            on: makeDate(year: 2026, month: 3, day: 22),
            settings: settings
        )
        _ = try harness.toggleCalendarPeriod(
            on: makeDate(year: 2026, month: 3, day: 22),
            settings: settings
        )

        let remainingRecords = try harness.records()

        #expect(remainingRecords.count == 1)
        #expect(remainingRecords.first?.isSeed == true)
        #expect(isSameDay(settings.lastPeriodStartDate, seedAnchor))
    }
}

@Suite("Cycle Prediction Audit - Simulator Seed")
struct CyclePredictionSimulatorSeedTests {
    @MainActor
    @Test("bootstrap installs realistic simulator demo data into an empty local store")
    func bootstrapInstallsSimulatorDemoDataIntoEmptyStore() throws {
        let harness = try TestStore()
        let viewModel = AppViewModel()
        let referenceDate = Calendar.current.startOfDay(for: .now)
        let runtime = SimulatorSeedRuntime(
            shouldInstallDemoData: true,
            shouldResetBeforeInstall: false,
            referenceDate: referenceDate
        )

        viewModel.bootstrapIfNeeded(
            settings: [],
            records: [],
            modelContext: harness.context,
            runtime: runtime
        )

        let settings = try harness.settings()
        let records = try harness.records()
        let entries = try harness.entries()
        let workouts = try harness.workouts()
        let metrics = try harness.metrics()
        let expectedCycleStart = Calendar.current.date(byAdding: .day, value: -11, to: referenceDate)

        #expect(settings.count == 1)
        #expect(settings.first?.onboardingCompleted == true)
        #expect(settings.first?.manualCycleLength == 29)
        #expect(settings.first?.manualPeriodDuration == 5)
        #expect(isSameDay(settings.first?.lastPeriodStartDate, expectedCycleStart ?? referenceDate))
        #expect(records.filter { $0.isSeed == false }.count == 5)
        #expect(entries.count == 5)
        #expect(workouts.count == 12)
        #expect(metrics.count == 5)

        let insights = InsightsViewModel()
        insights.update(
            settings: try #require(settings.first),
            records: records,
            workouts: workouts,
            metrics: metrics
        )

        #expect(insights.weightContextSummary != nil)
        #expect(Set(insights.personalInsights.map(\.icon)).isSuperset(of: [
            "gauge.with.dots.needle.67percent",
            "trophy.fill",
            "bolt.fill",
            "scalemass.fill",
        ]))
    }

    @MainActor
    @Test("bootstrap leaves existing local data untouched even when simulator demo seeding is enabled")
    func bootstrapKeepsExistingLocalDataUntouched() throws {
        let harness = try TestStore()
        let viewModel = AppViewModel()
        let referenceDate = Calendar.current.startOfDay(for: .now)
        let runtime = SimulatorSeedRuntime(
            shouldInstallDemoData: true,
            shouldResetBeforeInstall: false,
            referenceDate: referenceDate
        )
        let settings = CycleSettings(
            manualCycleLength: 28,
            manualPeriodDuration: 5,
            lastPeriodStartDate: referenceDate,
            onboardingCompleted: true,
            createdAt: referenceDate
        )
        let workout = WorkoutEntry(
            date: referenceDate,
            workoutType: WorkoutType.strength.rawValue,
            durationSeconds: 2_400,
            cycleDay: 1,
            phaseRaw: CyclePhase.menstruation.rawValue,
            rpe: 5,
            isPR: false,
            notes: "Bestehender lokaler Datensatz.",
            feelRaw: WorkoutFeel.normal.rawValue
        )

        harness.context.insert(settings)
        harness.context.insert(
            CycleRecord(
                startDate: referenceDate,
                endDate: referenceDate,
                periodDuration: 5,
                source: "manual"
            )
        )
        harness.context.insert(workout)
        try harness.context.save()

        viewModel.bootstrapIfNeeded(
            settings: try harness.settings(),
            records: try harness.records(),
            modelContext: harness.context,
            runtime: runtime
        )

        #expect(try harness.settings().count == 1)
        #expect(try harness.records().count == 1)
        #expect((try harness.entries()).isEmpty)
        #expect((try harness.workouts()).count == 1)
        #expect((try harness.metrics()).isEmpty)
        #expect((try harness.settings().first)?.manualCycleLength == 28)
    }

    @MainActor
    @Test("bootstrap can reset existing local data and reseed a deterministic simulator scenario")
    func bootstrapCanResetAndReseedDeterministicSimulatorScenario() throws {
        let harness = try TestStore()
        let viewModel = AppViewModel()
        let referenceDate = Calendar.current.startOfDay(for: .now)
        let runtime = SimulatorSeedRuntime(
            shouldInstallDemoData: true,
            shouldResetBeforeInstall: true,
            referenceDate: referenceDate
        )
        let settings = CycleSettings(
            manualCycleLength: 33,
            manualPeriodDuration: 7,
            lastPeriodStartDate: referenceDate,
            onboardingCompleted: true,
            createdAt: referenceDate
        )
        let metric = BodyMetric(
            date: referenceDate,
            weight: 70,
            isBloated: false,
            sourceRaw: BodyMetricSource.manual.rawValue
        )

        harness.context.insert(settings)
        harness.context.insert(
            CycleRecord(
                startDate: referenceDate,
                endDate: referenceDate,
                periodDuration: 7,
                source: "manual"
            )
        )
        harness.context.insert(metric)
        try harness.context.save()

        viewModel.bootstrapIfNeeded(
            settings: try harness.settings(),
            records: try harness.records(),
            modelContext: harness.context,
            runtime: runtime
        )

        #expect((try harness.settings()).count == 1)
        #expect((try harness.records()).filter { $0.isSeed == false }.count == 5)
        #expect((try harness.entries()).count == 5)
        #expect((try harness.workouts()).count == 12)
        #expect((try harness.metrics()).count == 5)
        #expect((try harness.settings().first)?.manualCycleLength == 29)
    }
}

@Suite("Cycle Prediction Audit - HealthKit Import")
struct CyclePredictionHealthKitImportTests {
    @MainActor
    @Test("spotting-only HealthKit previews do not advance the cycle anchor")
    func spottingOnlyHealthKitPreviewDoesNotAdvanceTheCycleAnchor() throws {
        let harness = try TestStore()
        let manager = HealthKitManager()
        let originalAnchor = makeDate(year: 2026, month: 3, day: 1)
        let spottingDate = makeDate(year: 2026, month: 3, day: 20)
        let settings = makeSettings(lastPeriodStartDate: originalAnchor)
        let preview = HealthKitManager.ImportPreview(
            candidates: [
                HealthKitManager.ImportCandidate(
                    date: spottingDate,
                    flow: .spotting,
                    details: []
                ),
            ],
            earliestDate: spottingDate,
            latestDate: spottingDate,
            suggestedLastPeriodStart: spottingDate
        )

        let importedCount = manager.importMenstrualFlowEntries(
            modelContext: harness.context,
            settings: settings,
            existingEntries: [],
            existingRecords: [],
            preview: preview
        )

        let records = try harness.records()

        #expect(importedCount == 1)
        #expect(records.isEmpty)
        #expect(isSameDay(settings.lastPeriodStartDate, originalAnchor))
    }

    @MainActor
    @Test("HealthKit preview resets stale anchors to the start of the latest non-spotting run")
    func healthKitPreviewResetsStaleAnchorsToLatestRunStart() throws {
        let harness = try TestStore()
        let manager = HealthKitManager()
        let originalAnchor = makeDate(year: 2026, month: 4, day: 1)
        let runStart = makeDate(year: 2026, month: 3, day: 20)
        let runEnd = makeDate(year: 2026, month: 3, day: 21)
        let settings = makeSettings(lastPeriodStartDate: originalAnchor)
        let preview = HealthKitManager.ImportPreview(
            candidates: [
                HealthKitManager.ImportCandidate(
                    date: runStart,
                    flow: .light,
                    details: []
                ),
                HealthKitManager.ImportCandidate(
                    date: runEnd,
                    flow: .medium,
                    details: []
                ),
            ],
            earliestDate: runStart,
            latestDate: runEnd,
            suggestedLastPeriodStart: runStart
        )

        let importedCount = manager.importMenstrualFlowEntries(
            modelContext: harness.context,
            settings: settings,
            existingEntries: [],
            existingRecords: [],
            preview: preview
        )

        let record = try #require(harness.records().first)

        #expect(importedCount == 2)
        #expect(isSameDay(record.startDate, runStart))
        #expect(isSameDay(record.endDate, runEnd))
        #expect(isSameDay(settings.lastPeriodStartDate, runStart))
    }
}

@Suite("Cycle Prediction Audit - Clue Import")
struct CyclePredictionClueImportTests {
    private let importer = ClueDataImporter()

    @MainActor
    @Test("Clue import ignores malformed and unsupported measurements")
    func clueImportIgnoresMalformedAndUnsupportedMeasurements() throws {
        let url = try writeClueMeasurements([
            clueMeasurement(id: "1", type: "period", date: "2026-03-01", option: "medium"),
            clueMeasurement(id: "2", type: "period", date: "not-a-date", option: "medium"),
            clueMeasurement(id: "3", type: "unsupported", date: "2026-03-02", option: "ignored"),
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let preview = try importer.prepareImport(
            from: url,
            existingEntries: [],
            existingRecords: []
        )

        #expect(preview.supportedMeasurementCount == 1)
        #expect(preview.ignoredMeasurementCount == 2)
        #expect(preview.candidates.count == 1)
        #expect(preview.recordCandidates.count == 1)
    }

    @MainActor
    @Test("Clue import merges period runs across a two-day gap")
    func clueImportMergesPeriodRunsAcrossATwoDayGap() throws {
        let url = try writeClueMeasurements([
            clueMeasurement(id: "1", type: "period", date: "2026-03-01", option: "light"),
            clueMeasurement(id: "2", type: "period", date: "2026-03-03", option: "medium"),
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let preview = try importer.prepareImport(
            from: url,
            existingEntries: [],
            existingRecords: []
        )
        let record = try #require(preview.recordCandidates.first)

        #expect(preview.recordCandidates.count == 1)
        #expect(isSameDay(record.startDate, makeDate(year: 2026, month: 3, day: 1)))
        #expect(isSameDay(record.endDate, makeDate(year: 2026, month: 3, day: 3)))
        #expect(record.periodDuration == 3)
    }

    @MainActor
    @Test("Clue import splits period runs once the gap exceeds two days")
    func clueImportSplitsPeriodRunsAfterAThreeDayGap() throws {
        let url = try writeClueMeasurements([
            clueMeasurement(id: "1", type: "period", date: "2026-03-01", option: "medium"),
            clueMeasurement(id: "2", type: "period", date: "2026-03-04", option: "medium"),
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let preview = try importer.prepareImport(
            from: url,
            existingEntries: [],
            existingRecords: []
        )

        #expect(preview.recordCandidates.count == 2)
        #expect(preview.recordCandidates.allSatisfy { $0.periodDuration == 1 })
    }

    @MainActor
    @Test("Clue import replaces a stale future anchor and preserves the import gap split")
    func clueImportReplacesStaleFutureAnchorAndPreservesGapSplit() throws {
        let harness = try TestStore()
        let settings = makeSettings(lastPeriodStartDate: makeDate(year: 2026, month: 4, day: 10))
        harness.context.insert(settings)
        try harness.context.save()

        let url = try writeClueMeasurements([
            clueMeasurement(id: "1", type: "period", date: "2026-03-01", option: "medium"),
            clueMeasurement(id: "2", type: "period", date: "2026-03-04", option: "medium"),
        ])
        defer { try? FileManager.default.removeItem(at: url) }

        let preview = try importer.prepareImport(
            from: url,
            existingEntries: [],
            existingRecords: []
        )
        let result = importer.importData(
            modelContext: harness.context,
            settings: settings,
            existingEntries: [],
            existingRecords: [],
            preview: preview
        )

        let records = try harness.records().filter { $0.isSeed == false }

        #expect(result.createdRecordCount == 2)
        #expect(records.count == 2)
        #expect(isSameDay(settings.lastPeriodStartDate, makeDate(year: 2026, month: 3, day: 4)))
    }
}

struct PhaseBoundaryCase: Sendable {
    let cycleLength: Int
    let periodDuration: Int
    let cycleDay: Int
    let expected: CyclePhase

    static let allCases: [PhaseBoundaryCase] = [
        .init(cycleLength: 21, periodDuration: 1, cycleDay: 1, expected: .menstruation),
        .init(cycleLength: 21, periodDuration: 1, cycleDay: 2, expected: .follicular),
        .init(cycleLength: 21, periodDuration: 1, cycleDay: 7, expected: .follicular),
        .init(cycleLength: 21, periodDuration: 1, cycleDay: 8, expected: .ovulation),
        .init(cycleLength: 21, periodDuration: 1, cycleDay: 11, expected: .luteal),
        .init(cycleLength: 28, periodDuration: 5, cycleDay: 5, expected: .menstruation),
        .init(cycleLength: 28, periodDuration: 5, cycleDay: 6, expected: .follicular),
        .init(cycleLength: 28, periodDuration: 5, cycleDay: 14, expected: .follicular),
        .init(cycleLength: 28, periodDuration: 5, cycleDay: 15, expected: .ovulation),
        .init(cycleLength: 28, periodDuration: 5, cycleDay: 18, expected: .luteal),
        .init(cycleLength: 45, periodDuration: 14, cycleDay: 14, expected: .menstruation),
        .init(cycleLength: 45, periodDuration: 14, cycleDay: 15, expected: .follicular),
        .init(cycleLength: 45, periodDuration: 14, cycleDay: 31, expected: .follicular),
        .init(cycleLength: 45, periodDuration: 14, cycleDay: 32, expected: .ovulation),
        .init(cycleLength: 45, periodDuration: 14, cycleDay: 35, expected: .luteal),
    ]
}

@MainActor
private struct TestStore {
    let container: ModelContainer
    let context: ModelContext

    init() throws {
        let schema = Schema([
            CycleEntry.self,
            CycleRecord.self,
            CycleSettings.self,
            WorkoutEntry.self,
            BodyMetric.self,
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        container = try ModelContainer(for: schema, configurations: [configuration])
        context = ModelContext(container)
    }

    func entries() throws -> [CycleEntry] {
        try context.fetch(
            FetchDescriptor<CycleEntry>(
                sortBy: [SortDescriptor(\.date)]
            )
        )
    }

    func records() throws -> [CycleRecord] {
        try context.fetch(
            FetchDescriptor<CycleRecord>(
                sortBy: [SortDescriptor(\.startDate)]
            )
        )
    }

    func settings() throws -> [CycleSettings] {
        try context.fetch(
            FetchDescriptor<CycleSettings>(
                sortBy: [SortDescriptor(\.createdAt)]
            )
        )
    }

    func workouts() throws -> [WorkoutEntry] {
        try context.fetch(
            FetchDescriptor<WorkoutEntry>(
                sortBy: [SortDescriptor(\.date)]
            )
        )
    }

    func metrics() throws -> [BodyMetric] {
        try context.fetch(
            FetchDescriptor<BodyMetric>(
                sortBy: [SortDescriptor(\.date)]
            )
        )
    }

    func savePeriod(
        on date: Date,
        using viewModel: TodayViewModel,
        settings: CycleSettings,
        healthKitManager: HealthKitManager
    ) async throws {
        let currentRecords = try records()
        let draft = PeriodLogDraft(
            date: date,
            flow: .medium,
            symptoms: [],
            mood: nil,
            energyLevel: 3,
            notes: ""
        )

        try await viewModel.save(
            draft: draft,
            modelContext: context,
            settings: settings,
            records: currentRecords,
            healthKitManager: healthKitManager
        )
    }

    @discardableResult
    func toggleCalendarPeriod(
        on date: Date,
        settings: CycleSettings
    ) throws -> Bool {
        let reconciler = PeriodTrackingReconciler()
        let normalizedDate = Calendar.current.startOfDay(for: date)
        let entry = try reconciler.upsertEntry(
            on: normalizedDate,
            modelContext: context
        ) { entry in
            let isTracked = entry.countsAsPeriodFlow
            entry.flow = isTracked ? nil : .medium
        }

        if shouldDeleteEntryAfterCalendarToggle(entry) {
            context.delete(entry)
        }

        let isNewCycle = reconciler.rebuildPredictionGroundTruth(
            settings: settings,
            modelContext: context,
            triggeringDate: entry.countsAsPeriodFlow ? normalizedDate : nil
        )
        try context.save()
        return isNewCycle
    }
}

private func makeSettings(
    manualCycleLength: Int? = nil,
    manualPeriodDuration: Int? = nil,
    lastPeriodStartDate: Date = makeDate(year: 2026, month: 3, day: 1)
) -> CycleSettings {
    CycleSettings(
        manualCycleLength: manualCycleLength,
        manualPeriodDuration: manualPeriodDuration,
        lastPeriodStartDate: lastPeriodStartDate
    )
}

private func makeRecord(
    length: Int?,
    startDate: Date,
    periodDuration: Int = 5,
    source: String = "manual"
) -> CycleRecord {
    let record = CycleRecord(
        startDate: startDate,
        periodDuration: periodDuration,
        source: source
    )
    record.calculatedLength = length
    return record
}

private func makeDate(year: Int, month: Int, day: Int) -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!

    let components = DateComponents(
        calendar: calendar,
        timeZone: calendar.timeZone,
        year: year,
        month: month,
        day: day,
        hour: 12
    )

    return components.date!
}

private func isSameDay(_ lhs: Date?, _ rhs: Date) -> Bool {
    guard let lhs else {
        return false
    }
    return Calendar.current.isDate(lhs, inSameDayAs: rhs)
}

private func shouldDeleteEntryAfterCalendarToggle(_ entry: CycleEntry) -> Bool {
    entry.flow == nil &&
    entry.symptoms.isEmpty &&
    entry.mood == nil &&
    entry.energyLevel == nil &&
    (entry.notes?.isEmpty ?? true)
}

private func makeRecords(from starts: [Date], periodDuration: Int = 5) -> [CycleRecord] {
    starts.enumerated().map { index, startDate in
        let nextStartDate = starts.indices.contains(index + 1) ? starts[index + 1] : nil
        let record = CycleRecord(
            startDate: startDate,
            endDate: Calendar.current.date(byAdding: .day, value: periodDuration - 1, to: startDate),
            periodDuration: periodDuration,
            source: "manual"
        )

        if let nextStartDate {
            record.calculatedLength = Calendar.current.dateComponents(
                [.day],
                from: startDate,
                to: nextStartDate
            ).day
        } else {
            record.calculatedLength = nil
        }

        return record
    }
}

private func rigidAverageNextStart(
    calculator: CycleCalculator,
    settings: CycleSettings,
    records: [CycleRecord]
) -> Date? {
    Calendar.current.date(
        byAdding: .day,
        value: calculator.effectiveCycleLength(settings: settings, records: records),
        to: settings.lastPeriodStartDate
    )
}

private func dayDistance(_ lhs: Date, _ rhs: Date) -> Int {
    abs(Calendar.current.dateComponents([.day], from: lhs, to: rhs).day ?? 0)
}

private func writeClueMeasurements(_ measurements: [[String: Any]]) throws -> URL {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent(UUID().uuidString)
        .appendingPathExtension("json")
    let data = try JSONSerialization.data(withJSONObject: measurements, options: [.sortedKeys])
    try data.write(to: url)
    return url
}

private func clueMeasurement(id: String, type: String, date: String, option: String) -> [String: Any] {
    [
        "date": date,
        "id": id,
        "type": type,
        "value": [
            "option": option,
        ],
    ]
}
