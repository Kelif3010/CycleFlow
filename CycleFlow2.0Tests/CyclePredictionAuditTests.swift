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

@Suite("Cycle Prediction Audit - Reconciliation")
struct CyclePredictionReconciliationTests {
    @MainActor
    @Test("saving within six days extends the current period record")
    func savingWithinSixDaysExtendsTheCurrentPeriodRecord() async throws {
        let harness = try TestStore()
        let viewModel = TodayViewModel()
        let healthKitManager = HealthKitManager()
        let start = makeDate(year: 2026, month: 3, day: 1)
        let followUp = makeDate(year: 2026, month: 3, day: 7)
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
        #expect(record.periodDuration == 7)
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
}

@Suite("Cycle Prediction Audit - Clue Import")
struct CyclePredictionClueImportTests {
    private let importer = ClueDataImporter()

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

        await viewModel.save(
            draft: draft,
            modelContext: context,
            settings: settings,
            records: currentRecords,
            healthKitManager: healthKitManager
        )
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
