import Foundation
import SwiftData
import Testing
@testable import CycleFlow

@Suite("CycleCalculator")
@MainActor
struct CycleCalculatorTests {
    private let calculator = CycleCalculator()
    private let calendar = Calendar(identifier: .gregorian)

    @Test("cycleDay returns day 1 on the period start")
    func cycleDayReturnsOneOnStartDate() {
        let start = makeDate(year: 2026, month: 3, day: 17)

        let day = calculator.cycleDay(
            from: start,
            cycleLength: 28,
            referenceDate: start
        )

        #expect(day == 1)
    }

    @Test("cycleDay wraps correctly in a normal cycle")
    func cycleDayWrapsWithinCycleLength() {
        let start = makeDate(year: 2026, month: 3, day: 1)
        let reference = makeDate(year: 2026, month: 3, day: 30)

        let day = calculator.cycleDay(
            from: start,
            cycleLength: 28,
            referenceDate: reference
        )

        #expect(day == 2)
    }

    @Test("cycleDay handles dates before the last period start")
    func cycleDayHandlesNegativeOffsets() {
        let start = makeDate(year: 2026, month: 3, day: 10)
        let reference = makeDate(year: 2026, month: 3, day: 5)

        let day = calculator.cycleDay(
            from: start,
            cycleLength: 28,
            referenceDate: reference
        )

        #expect(day == 24)
    }

    @Test("cycleDay handles year boundaries")
    func cycleDayHandlesYearBoundary() {
        let start = makeDate(year: 2025, month: 12, day: 30)
        let reference = makeDate(year: 2026, month: 1, day: 2)

        let day = calculator.cycleDay(
            from: start,
            cycleLength: 28,
            referenceDate: reference
        )

        #expect(day == 4)
    }

    @Test("cycleDay handles leap years")
    func cycleDayHandlesLeapYear() {
        let start = makeDate(year: 2024, month: 2, day: 28)
        let reference = makeDate(year: 2024, month: 3, day: 1)

        let day = calculator.cycleDay(
            from: start,
            cycleLength: 28,
            referenceDate: reference
        )

        #expect(day == 3)
    }

    @Test(
        "phase returns the expected phase across boundaries",
        arguments: [
            (1, CyclePhase.menstruation),
            (5, CyclePhase.menstruation),
            (6, CyclePhase.follicular),
            (14, CyclePhase.follicular),
            (15, CyclePhase.ovulation),
            (17, CyclePhase.ovulation),
            (18, CyclePhase.luteal),
            (28, CyclePhase.luteal),
        ]
    )
    func phaseMatchesSpecBoundaries(day: Int, expected: CyclePhase) {
        let phase = calculator.phase(
            cycleDay: day,
            periodDuration: 5,
            cycleLength: 28
        )

        #expect(phase == expected)
    }

    @Test(
        "power window follows the product range from day 4 through day 12",
        arguments: [
            (3, false),
            (4, true),
            (5, true),
            (12, true),
            (13, false),
        ]
    )
    func powerWindowMatchesProductRange(day: Int, expected: Bool) {
        #expect(calculator.isPowerWindow(cycleDay: day, cycleLength: 28) == expected)
    }

    @Test("adaptiveCycleLength uses a single observed cycle length before falling back")
    func adaptiveCycleLengthUsesSingleObservedCycle() {
        let records = [makeRecord(length: 27)]

        let length = calculator.adaptiveCycleLength(from: records)

        #expect(length == 27)
    }

    @Test("adaptiveCycleLength weights newer data more heavily with two cycles")
    func adaptiveCycleLengthUsesWeightedAverageForTwoCycles() {
        let records = [
            makeRecord(length: 28),
            makeRecord(length: 30),
        ]

        let length = calculator.adaptiveCycleLength(from: records)

        #expect(length == 29)
    }

    @Test("adaptiveCycleLength weights newer data more heavily with three cycles")
    func adaptiveCycleLengthUsesWeightedAverageForThreeCycles() {
        let records = [
            makeRecord(length: 28),
            makeRecord(length: 30),
            makeRecord(length: 32),
        ]

        let length = calculator.adaptiveCycleLength(from: records)

        #expect(length == 31)
    }

    @Test("adaptiveCycleLength uses only the most recent four valid cycles")
    func adaptiveCycleLengthUsesOnlyMostRecentFourCycles() {
        let records = [
            makeRecord(length: 25),
            makeRecord(length: 26),
            makeRecord(length: 27),
            makeRecord(length: 28),
            makeRecord(length: 29),
            makeRecord(length: 30),
            makeRecord(length: 31),
        ]

        let length = calculator.adaptiveCycleLength(from: records)

        // suffix(4) = [28,29,30,31], weighted average ≈ 30.0, median ≈ 29.5, blended ≈ 30
        #expect(length == 30)
    }

    @Test("adaptiveCycleLength ignores outliers outside the supported range")
    func adaptiveCycleLengthIgnoresOutliers() {
        let records = [
            makeRecord(length: 26),
            makeRecord(length: 50),
            makeRecord(length: 29),
            makeRecord(length: 18),
            makeRecord(length: 31),
        ]

        let length = calculator.adaptiveCycleLength(from: records)

        // Valid lengths: [26, 29, 31], weighted avg ≈ 29.5, median = 29, blended ≈ 29
        #expect(length == 29)
    }

    @Test("adaptiveCycleLength uses true recency when app records are sorted newest first")
    func adaptiveCycleLengthUsesChronologicalRecency() {
        let records = [
            makeRecord(length: 34, startDate: makeDate(year: 2026, month: 6, day: 1)),
            makeRecord(length: 34, startDate: makeDate(year: 2026, month: 5, day: 1)),
            makeRecord(length: 24, startDate: makeDate(year: 2026, month: 4, day: 1)),
            makeRecord(length: 24, startDate: makeDate(year: 2026, month: 3, day: 1)),
            makeRecord(length: 24, startDate: makeDate(year: 2026, month: 2, day: 1)),
            makeRecord(length: 24, startDate: makeDate(year: 2026, month: 1, day: 1)),
        ]

        let length = calculator.adaptiveCycleLength(from: records)

        // suffix(4) chronologically = [Mar:24, Apr:24, May:34, Jun:34]
        // weighted average ≈ 31.0, median ≈ 29.0, blended ≈ 30.5 → 31
        #expect(length == 31)
    }

    @Test("effective cycle values prefer observed records over onboarding defaults")
    func effectiveCycleValuesPreferObservedRecords() {
        let settings = CycleSettings(manualCycleLength: 28, manualPeriodDuration: 5)
        let records = [
            makeRecord(length: 33, startDate: makeDate(year: 2026, month: 2, day: 1), periodDuration: 7),
            makeRecord(
                length: nil,
                startDate: makeDate(year: 2026, month: 1, day: 1),
                periodDuration: 5,
                source: "seed"
            ),
        ]

        let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)

        #expect(cycleLength == 33)
        #expect(periodDuration == 7)
    }

    @Test("manual calculation mode prefers manually configured values")
    func manualCalculationModePrefersManualValues() {
        let settings = CycleSettings(manualCycleLength: 28, manualPeriodDuration: 5)
        settings.calculationMode = .manual
        let records = [
            makeRecord(length: 33, startDate: makeDate(year: 2026, month: 2, day: 1), periodDuration: 7),
        ]

        let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)

        #expect(cycleLength == 28)
        #expect(periodDuration == 5)
    }

    @Test("confidence is low when there are fewer than three valid cycle lengths")
    func confidenceIsLowForInsufficientHistory() {
        let records = [
            makeRecord(length: 28),
            makeRecord(length: 29),
        ]

        let confidence = calculator.confidence(from: records)

        #expect(confidence == .low)
    }

    @Test("confidence is high for stable cycle lengths with sufficient history")
    func confidenceIsHighForStableHistory() {
        let records = [
            makeRecord(length: 28),
            makeRecord(length: 29),
            makeRecord(length: 28),
            makeRecord(length: 29),
            makeRecord(length: 28),
        ]

        let confidence = calculator.confidence(from: records)

        #expect(confidence == .high)
    }

    @Test("confidence is medium for moderately variable cycle lengths")
    func confidenceIsMediumForModerateVariance() {
        let records = [
            makeRecord(length: 26),
            makeRecord(length: 32),
            makeRecord(length: 28),
            makeRecord(length: 34),
        ]

        let confidence = calculator.confidence(from: records)

        #expect(confidence == .medium)
    }

    @Test("confidence is low for highly variable cycle lengths")
    func confidenceIsLowForHighVariance() {
        let records = [
            makeRecord(length: 21),
            makeRecord(length: 35),
            makeRecord(length: 28),
            makeRecord(length: 45),
        ]

        let confidence = calculator.confidence(from: records)

        #expect(confidence == .low)
    }

    @Test("forecast returns the requested number of days starting today")
    func forecastReturnsRequestedNumberOfDays() {
        let today = calendar.startOfDay(for: .now)
        let settings = makeSettings(lastPeriodStartDate: today)

        let forecast = calculator.forecast(
            settings: settings,
            cycleLength: 28,
            periodDuration: 5,
            days: 90
        )

        let first = forecast.first
        let last = forecast.last

        #expect(forecast.count == 90)
        #expect(first != nil)
        #expect(last != nil)

        guard let first, let last else {
            return
        }

        #expect(calendar.isDate(first.date, inSameDayAs: today))
        #expect(first.cycleDay == 1)
        #expect(first.phase == .menstruation)
        #expect(first.isPredictedPeriodStart)
        #expect(first.energyScore == CyclePhase.menstruation.energyScore)
        #expect(first.strengthScore == CyclePhase.menstruation.strengthScore)
        #expect(calendar.dateComponents([.day], from: today, to: last.date).day == 89)
    }

    @Test("forecast marks predicted ovulation on the unified ovulation day")
    func forecastMarksPredictedOvulation() {
        let today = calendar.startOfDay(for: .now)
        let settings = makeSettings(lastPeriodStartDate: today)

        let forecast = calculator.forecast(
            settings: settings,
            cycleLength: 28,
            periodDuration: 5,
            days: 20
        )

        let ovulationDay = forecast.first(where: \.isPredictedOvulation)
        #expect(ovulationDay != nil)

        guard let ovulationDay else {
            return
        }

        #expect(ovulationDay.cycleDay == 15)
        #expect(ovulationDay.phase == .ovulation)
        #expect(calendar.dateComponents([.day], from: today, to: ovulationDay.date).day == 14)
    }

    @Test("forecast rolls into the next cycle and marks another period start")
    func forecastRollsIntoNextCycle() {
        let today = calendar.startOfDay(for: .now)
        let settings = makeSettings(lastPeriodStartDate: today)

        let forecast = calculator.forecast(
            settings: settings,
            cycleLength: 28,
            periodDuration: 5,
            days: 35
        )

        let secondPeriodStart = forecast.dropFirst().first(where: \.isPredictedPeriodStart)
        #expect(secondPeriodStart != nil)

        guard let secondPeriodStart else {
            return
        }

        #expect(secondPeriodStart.cycleDay == 1)
        #expect(calendar.dateComponents([.day], from: today, to: secondPeriodStart.date).day == 28)
    }

    @Test("daysUntilNextPeriod matches the spec formula")
    func daysUntilNextPeriodMatchesSpec() {
        #expect(calculator.daysUntilNextPeriod(currentCycleDay: 1, cycleLength: 28) == 28)
        #expect(calculator.daysUntilNextPeriod(currentCycleDay: 28, cycleLength: 28) == 1)
        #expect(calculator.daysUntilNextPeriod(currentCycleDay: 12, cycleLength: 28) == 17)
    }

    @Test("daysUntilOvulation handles current and next-cycle ovulation windows")
    func daysUntilOvulationMatchesSpec() {
        #expect(calculator.daysUntilOvulation(currentCycleDay: 10, cycleLength: 28) == 5)
        #expect(calculator.daysUntilOvulation(currentCycleDay: 15, cycleLength: 28) == 0)
        #expect(calculator.daysUntilOvulation(currentCycleDay: 16, cycleLength: 28) == 27)
    }

    private func makeDate(year: Int, month: Int, day: Int) -> Date {
        let components = DateComponents(
            calendar: calendar,
            timeZone: TimeZone(secondsFromGMT: 0),
            year: year,
            month: month,
            day: day,
            hour: 12
        )
        return components.date!
    }

    private func makeRecord(
        length: Int?,
        startDate: Date = Date(),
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

    private func makeSettings(lastPeriodStartDate: Date) -> CycleSettings {
        let settings = CycleSettings()
        settings.lastPeriodStartDate = lastPeriodStartDate
        return settings
    }
}

@Suite("InsightsViewModel")
struct InsightsViewModelTests {
    @MainActor
    @Test("phase detail exposes derived workout stats and related insights")
    func phaseDetailExposesDerivedWorkoutStats() {
        let viewModel = InsightsViewModel()
        let settings = CycleSettings(manualCycleLength: 28, manualPeriodDuration: 5)
        settings.calculationMode = .manual

        let workouts = [
            makeWorkout(phase: .follicular, type: "Run", minutes: 40, energy: 320, heartRate: 148, cycleDay: 7),
            makeWorkout(phase: .follicular, type: "Run", minutes: 60, energy: 520, heartRate: 160, cycleDay: 10),
            makeWorkout(phase: .follicular, type: "Yoga", minutes: 35, energy: 140, heartRate: 108, cycleDay: 13),
            makeWorkout(phase: .menstruation, type: "Walk", minutes: 20, energy: 80, heartRate: 98, cycleDay: 2),
        ]

        viewModel.update(settings: settings, records: [], workouts: workouts)

        let detail = viewModel.phaseDetail(for: .follicular)

        #expect(detail != nil)
        guard let detail else {
            return
        }

        #expect(detail.rangeLabel == "T6-T14")
        #expect(detail.phaseDurationDays == 9)
        #expect(detail.workouts == 3)
        #expect(detail.workoutSharePercent == 75)
        #expect(detail.topSessions == 3)
        #expect(detail.longestSessionMinutes == 60)
        #expect(detail.mostCommonWorkoutType == "Run")
        #expect(detail.averageDurationMinutes != nil)
        #expect(detail.averageEnergyKcal != nil)
        #expect(detail.averageHeartRate != nil)
        #expect(detail.relatedInsights.isEmpty == false)
    }

    @MainActor
    @Test("phase detail still exposes cycle profile when no workouts exist in that phase")
    func phaseDetailFallsBackToCycleProfileWithoutWorkouts() {
        let viewModel = InsightsViewModel()
        let settings = CycleSettings(manualCycleLength: 28, manualPeriodDuration: 5)
        settings.calculationMode = .manual

        let workouts = [
            makeWorkout(phase: .follicular, type: "Run", minutes: 40, energy: 320, heartRate: 148, cycleDay: 7),
            makeWorkout(phase: .follicular, type: "Strength", minutes: 50, energy: 430, heartRate: 154, cycleDay: 11),
        ]

        viewModel.update(settings: settings, records: [], workouts: workouts)

        let detail = viewModel.phaseDetail(for: .ovulation)

        #expect(detail != nil)
        guard let detail else {
            return
        }

        #expect(detail.rangeLabel == "T15-T17")
        #expect(detail.phaseDurationDays == 3)
        #expect(detail.workouts == 0)
        #expect(detail.workoutSharePercent == 0)
        #expect(detail.averageDurationMinutes == nil)
        #expect(detail.mostCommonWorkoutType == nil)
        #expect(detail.relatedInsights.isEmpty)
    }

    @MainActor
    @Test("InsightsViewModel calculates average RPE per phase")
    func insightsCalculatesRPE() {
        let viewModel = InsightsViewModel()
        let settings = CycleSettings(manualCycleLength: 28, manualPeriodDuration: 5)
        settings.calculationMode = .manual

        let workouts = [
            // Luteal: 2 workouts, avg RPE = 7.5
            WorkoutEntry(
                workoutType: "Strength", durationSeconds: 1800, cycleDay: 20, phaseRaw: CyclePhase.luteal.rawValue, rpe: 7
            ),
            WorkoutEntry(
                workoutType: "Strength", durationSeconds: 1800, cycleDay: 22, phaseRaw: CyclePhase.luteal.rawValue, rpe: 8
            ),
            // Follicular: 1 workout, RPE = 5
            WorkoutEntry(
                workoutType: "Run", durationSeconds: 1800, cycleDay: 8, phaseRaw: CyclePhase.follicular.rawValue, rpe: 5
            ),
            // Ovulation: No RPE
            WorkoutEntry(
                workoutType: "Yoga", durationSeconds: 1800, cycleDay: 14, phaseRaw: CyclePhase.ovulation.rawValue, rpe: nil
            )
        ]

        viewModel.update(settings: settings, records: [], workouts: workouts)

        let lutealPoint = viewModel.workoutRPEByPhase.first { $0.phase == .luteal }
        #expect(lutealPoint != nil)
        #expect(lutealPoint?.averageRPE == 7.5)

        let follicularPoint = viewModel.workoutRPEByPhase.first { $0.phase == .follicular }
        #expect(follicularPoint != nil)
        #expect(follicularPoint?.averageRPE == 5.0)

        let ovulationPoint = viewModel.workoutRPEByPhase.first { $0.phase == .ovulation }
        #expect(ovulationPoint == nil) // Should be excluded if no valid RPE data
    }

    @MainActor
    @Test("InsightsViewModel generates harder RPE insight")
    func insightsGeneratesHarderRPEInsight() {
        let viewModel = InsightsViewModel()
        let settings = CycleSettings()

        let workouts = [
            // High RPE in Luteal (>= 3 required)
            WorkoutEntry(cycleDay: 20, phaseRaw: CyclePhase.luteal.rawValue, rpe: 9),
            WorkoutEntry(cycleDay: 21, phaseRaw: CyclePhase.luteal.rawValue, rpe: 9),
            WorkoutEntry(cycleDay: 22, phaseRaw: CyclePhase.luteal.rawValue, rpe: 9),
            // Low RPE elsewhere (>= 5 required)
            WorkoutEntry(cycleDay: 7, phaseRaw: CyclePhase.follicular.rawValue, rpe: 4),
            WorkoutEntry(cycleDay: 8, phaseRaw: CyclePhase.follicular.rawValue, rpe: 4),
            WorkoutEntry(cycleDay: 9, phaseRaw: CyclePhase.follicular.rawValue, rpe: 4),
            WorkoutEntry(cycleDay: 10, phaseRaw: CyclePhase.follicular.rawValue, rpe: 4),
            WorkoutEntry(cycleDay: 11, phaseRaw: CyclePhase.follicular.rawValue, rpe: 4),
        ]

        viewModel.update(settings: settings, records: [], workouts: workouts)

        let hardInsight = viewModel.workoutInsights.first { $0.message.contains("anstrengender") }
        #expect(hardInsight != nil)
        #expect(hardInsight?.phase == .luteal)
    }

    @MainActor
    @Test("InsightsViewModel generates PR Prediction when PRs cluster in power window")
    func insightsGeneratesPRPrediction() {
        let viewModel = InsightsViewModel()
        let settings = CycleSettings(manualCycleLength: 28, manualPeriodDuration: 5)
        settings.calculationMode = .manual

        // Power window for 28-day cycle: days 9-13 (ovulationDay=14, window=14-5 to 14-1)
        let workouts = [
            // PRs in power window (3 of 4 = 75% >= 40% threshold)
            WorkoutEntry(cycleDay: 9, phaseRaw: CyclePhase.follicular.rawValue, isPR: true),
            WorkoutEntry(cycleDay: 11, phaseRaw: CyclePhase.follicular.rawValue, isPR: true),
            WorkoutEntry(cycleDay: 13, phaseRaw: CyclePhase.ovulation.rawValue, isPR: true),
            // PR outside power window
            WorkoutEntry(cycleDay: 22, phaseRaw: CyclePhase.luteal.rawValue, isPR: true),
        ]

        viewModel.update(settings: settings, records: [], workouts: workouts)

        let prediction = viewModel.prPredictionInsight
        #expect(prediction != nil)
        #expect(prediction?.title.contains("Power") ?? false)
        #expect(prediction?.phase == .ovulation)
    }

    @MainActor
    @Test("InsightsViewModel generates caution for hard luteal phase")
    func insightsGeneratesCautionForHardPhase() {
        let viewModel = InsightsViewModel()
        let settings = CycleSettings()

        let workouts = [
            // Luteal: High RPE (>= 3 required)
            WorkoutEntry(cycleDay: 20, phaseRaw: CyclePhase.luteal.rawValue, rpe: 9),
            WorkoutEntry(cycleDay: 21, phaseRaw: CyclePhase.luteal.rawValue, rpe: 9),
            WorkoutEntry(cycleDay: 22, phaseRaw: CyclePhase.luteal.rawValue, rpe: 9),
            // Other phases: Low RPE (>= 5 required)
            WorkoutEntry(cycleDay: 7, phaseRaw: CyclePhase.follicular.rawValue, rpe: 3),
            WorkoutEntry(cycleDay: 8, phaseRaw: CyclePhase.follicular.rawValue, rpe: 3),
            WorkoutEntry(cycleDay: 9, phaseRaw: CyclePhase.follicular.rawValue, rpe: 3),
            WorkoutEntry(cycleDay: 10, phaseRaw: CyclePhase.follicular.rawValue, rpe: 3),
            WorkoutEntry(cycleDay: 11, phaseRaw: CyclePhase.follicular.rawValue, rpe: 3),
        ]

        viewModel.update(settings: settings, records: [], workouts: workouts)

        let caution = viewModel.workoutInsights.first { $0.message.contains("anstrengender") }
        #expect(caution != nil)
        #expect(caution?.phase == .luteal)
    }

    private func makeWorkout(
        phase: CyclePhase,
        type: String,
        minutes: Double,
        energy: Double,
        heartRate: Double,
        cycleDay: Int
    ) -> WorkoutEntry {
        WorkoutEntry(
            workoutType: type,
            durationSeconds: minutes * 60,
            activeEnergyKcal: energy,
            avgHeartRate: heartRate,
            cycleDay: cycleDay,
            phaseRaw: phase.rawValue
        )
    }
}

@Suite("WorkoutLogging")
struct WorkoutLoggingTests {
    @MainActor
    @Test("WorkoutEntry stores RPE and PR correctly")
    func workoutEntryStoresRpeAndPr() {
        let entry = WorkoutEntry(
            workoutType: WorkoutType.strength.rawValue,
            durationSeconds: 3600,
            cycleDay: 14,
            phaseRaw: CyclePhase.ovulation.rawValue,
            rpe: 8,
            isPR: true,
            prValue: 100.0,
            prUnit: "kg",
            notes: "Fühlte mich stark",
            feelRaw: WorkoutFeel.strong.rawValue
        )

        #expect(entry.rpe == 8)
        #expect(entry.isPR == true)
        #expect(entry.prValue == 100.0)
        #expect(entry.prUnit == "kg")
        #expect(entry.notes == "Fühlte mich stark")
        #expect(entry.feelRaw == WorkoutFeel.strong.rawValue)
        #expect(entry.phase == .ovulation)
    }

    @MainActor
    @Test("WorkoutLogViewModel persists PR value and unit when PR is enabled")
    func savePersistsPrFieldsWhenEnabled() throws {
        let viewModel = WorkoutLogViewModel()
        viewModel.date = makeDate(year: 2026, month: 3, day: 15)
        viewModel.selectedType = .strength
        viewModel.durationMinutes = 30
        viewModel.rpe = 9
        viewModel.isPR = true
        viewModel.prValue = 100.0
        viewModel.prUnit = "kg"
        viewModel.feel = .strong
        viewModel.notes = "Hartes Training"

        let container = try makeWorkoutContainer()
        let settings = makeWorkoutSettings(lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 1))

        try viewModel.save(modelContext: container.mainContext, settings: settings, records: [])

        let entry = try #require(fetchWorkouts(from: container.mainContext).onlyElement)
        #expect(entry.workoutType == WorkoutType.strength.rawValue)
        #expect(entry.durationSeconds == 1800)
        #expect(entry.rpe == 9)
        #expect(entry.isPR == true)
        #expect(entry.prValue == 100.0)
        #expect(entry.prUnit == "kg")
        #expect(entry.feelRaw == WorkoutFeel.strong.rawValue)
        #expect(entry.notes == "Hartes Training")
    }

    @MainActor
    @Test("WorkoutLogViewModel clears PR value and unit when PR is disabled")
    func saveClearsPrFieldsWhenDisabled() throws {
        let viewModel = WorkoutLogViewModel()
        viewModel.date = makeDate(year: 2026, month: 3, day: 15)
        viewModel.isPR = false
        viewModel.prValue = 140.0
        viewModel.prUnit = "lbs"

        let container = try makeWorkoutContainer()
        let settings = makeWorkoutSettings(lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 1))

        try viewModel.save(modelContext: container.mainContext, settings: settings, records: [])

        let entry = try #require(fetchWorkouts(from: container.mainContext).onlyElement)
        #expect(entry.isPR == false)
        #expect(entry.prValue == nil)
        #expect(entry.prUnit == nil)
    }

    @MainActor
    @Test("WorkoutLogViewModel tolerates enabled PR entries without a numeric value")
    func saveAllowsMissingPrValue() throws {
        let viewModel = WorkoutLogViewModel()
        viewModel.date = makeDate(year: 2026, month: 3, day: 15)
        viewModel.isPR = true
        viewModel.prValue = nil
        viewModel.prUnit = "kg"

        let container = try makeWorkoutContainer()
        let settings = makeWorkoutSettings(lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 1))

        try viewModel.save(modelContext: container.mainContext, settings: settings, records: [])

        let entry = try #require(fetchWorkouts(from: container.mainContext).onlyElement)
        #expect(entry.isPR == true)
        #expect(entry.prValue == nil)
        #expect(entry.prUnit == "kg")
    }

    @MainActor
    private func makeWorkoutContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(for: WorkoutEntry.self, configurations: configuration)
    }

    @MainActor
    private func fetchWorkouts(from modelContext: ModelContext) throws -> [WorkoutEntry] {
        let descriptor = FetchDescriptor<WorkoutEntry>(
            sortBy: [SortDescriptor(\WorkoutEntry.date)]
        )
        return try modelContext.fetch(descriptor)
    }

    private func makeWorkoutSettings(lastPeriodStartDate: Date) -> CycleSettings {
        let settings = CycleSettings(manualCycleLength: 28, manualPeriodDuration: 5)
        settings.calculationMode = .manual
        settings.lastPeriodStartDate = lastPeriodStartDate
        return settings
    }

    private func makeDate(year: Int, month: Int, day: Int) -> Date {
        let calendar = Calendar(identifier: .gregorian)
        let components = DateComponents(
            calendar: calendar,
            timeZone: TimeZone(secondsFromGMT: 0),
            year: year,
            month: month,
            day: day,
            hour: 12
        )
        return components.date!
    }
}

@Suite("BodyWeightLogging")
struct BodyWeightLoggingTests {
    @Test("BodyMetric initializes correctly")
    func bodyMetricInitialization() {
        let metric = BodyMetric(
            weight: 65.5,
            isBloated: true,
            notes: "Test Note",
            sourceRaw: BodyMetricSource.manual.rawValue,
            phaseRaw: CyclePhase.luteal.rawValue,
            cycleDay: 22
        )

        #expect(metric.weight == 65.5)
        #expect(metric.isBloated == true)
        #expect(metric.source == .manual)
        #expect(metric.phase == .luteal)
        #expect(metric.cycleDay == 22)
    }

    @MainActor
    @Test("BodyWeightLogViewModel calculates luteal context from cycle data")
    func updateContextCalculatesLutealSnapshot() {
        let viewModel = BodyWeightLogViewModel()
        viewModel.date = makeDate(year: 2026, month: 3, day: 22)
        let settings = makeBodyWeightSettings(lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 1))

        viewModel.updateContext(settings: settings, records: [])

        #expect(viewModel.currentCycleDay == 22)
        #expect(viewModel.currentPhase == .luteal)
        #expect(viewModel.shouldShowBloatingToggle == true)
        #expect(viewModel.phaseContextMessage.isEmpty == false)
    }

    @MainActor
    @Test("BodyWeightLogViewModel persists weight and cycle snapshot via SwiftData")
    func savePersistsWeightAndCycleSnapshot() throws {
        let viewModel = BodyWeightLogViewModel()
        viewModel.date = makeDate(year: 2026, month: 3, day: 22)
        viewModel.weight = 64.7
        viewModel.isBloated = true
        viewModel.notes = "Mehr Salz als sonst"

        let settings = makeBodyWeightSettings(lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 1))
        viewModel.updateContext(settings: settings, records: [])

        let container = try makeBodyMetricContainer()
        try viewModel.save(modelContext: container.mainContext)

        let metric = try #require(fetchBodyMetrics(from: container.mainContext).onlyElement)
        #expect(metric.weight == 64.7)
        #expect(metric.isBloated == true)
        #expect(metric.notes == "Mehr Salz als sonst")
        #expect(metric.phase == .luteal)
        #expect(metric.cycleDay == 22)
        #expect(metric.source == .manual)
    }

    @MainActor
    @Test("BodyMetricAnalyzer prefers manual entries over Apple Health on the same day")
    func analyzerPrefersManualEntryOnSameDay() {
        let analyzer = BodyMetricAnalyzer(calendar: Calendar(identifier: .gregorian))
        let day = makeDate(year: 2026, month: 3, day: 22)
        let importedMetric = BodyMetric(
            date: day.addingTimeInterval(8 * 3600),
            weight: 65.1,
            healthKitUUID: UUID().uuidString,
            sourceRaw: BodyMetricSource.appleHealth.rawValue,
            phaseRaw: CyclePhase.luteal.rawValue,
            cycleDay: 22
        )
        let manualMetric = BodyMetric(
            date: day.addingTimeInterval(20 * 3600),
            weight: 64.8,
            notes: "Manuell bestaetigt",
            sourceRaw: BodyMetricSource.manual.rawValue,
            phaseRaw: CyclePhase.luteal.rawValue,
            cycleDay: 22
        )
        let previousMetric = BodyMetric(
            date: makeDate(year: 2026, month: 3, day: 18),
            weight: 64.1,
            sourceRaw: BodyMetricSource.appleHealth.rawValue,
            phaseRaw: CyclePhase.follicular.rawValue,
            cycleDay: 18
        )

        let summary = analyzer.summary(
            from: [importedMetric, manualMetric, previousMetric],
            referenceDate: day.addingTimeInterval(22 * 3600)
        )

        let resolvedSummary = try? #require(summary)
        #expect(resolvedSummary?.latestMetric.id == manualMetric.id)
        #expect(resolvedSummary?.latestMetric.source == .manual)
        #expect(abs((resolvedSummary?.deltaKg ?? 0) - 0.7) < 0.0001)
    }

    @MainActor
    @Test("TodayViewModel surfaces a recent weight summary")
    func todayViewModelSurfacesWeightSummary() {
        let viewModel = TodayViewModel()
        let settings = makeBodyWeightSettings(lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 1))
        let latestMetric = BodyMetric(
            date: makeDate(year: 2026, month: 3, day: 22),
            weight: 64.9,
            isBloated: true,
            sourceRaw: BodyMetricSource.manual.rawValue,
            phaseRaw: CyclePhase.luteal.rawValue,
            cycleDay: 22
        )
        let previousMetric = BodyMetric(
            date: makeDate(year: 2026, month: 3, day: 17),
            weight: 64.1,
            sourceRaw: BodyMetricSource.appleHealth.rawValue,
            phaseRaw: CyclePhase.follicular.rawValue,
            cycleDay: 17
        )

        viewModel.update(
            settings: settings,
            records: [],
            entries: [],
            metrics: [latestMetric, previousMetric]
        )

        let summary = try? #require(viewModel.weightSummary)
        #expect(summary?.latestMetric.id == latestMetric.id)
        #expect(summary?.retentionContext == .likelyLutealRetention)
        #expect(abs((summary?.deltaKg ?? 0) - 0.8) < 0.0001)
    }

    @MainActor
    @Test("TodayViewModel prefills today's period draft from an existing entry")
    func todayViewModelPrefillsTodaysDraftFromExistingEntry() {
        let viewModel = TodayViewModel()
        let referenceDate = makeDate(year: 2026, month: 3, day: 20)
        let existingEntry = CycleEntry(
            date: referenceDate,
            flowRaw: FlowIntensity.heavy.rawValue,
            symptomsRaw: [Symptom.cramps.rawValue, Symptom.fatigue.rawValue],
            moodRaw: Mood.irritable.rawValue,
            energyLevel: 2,
            notes: "Bereits gestartet"
        )

        let draft = viewModel.makeDraft(
            from: [existingEntry],
            referenceDate: referenceDate.addingTimeInterval(14 * 3600)
        )

        #expect(Calendar.current.isDate(draft.date, inSameDayAs: referenceDate))
        #expect(draft.flow == .heavy)
        #expect(draft.symptoms == Set([.cramps, .fatigue]))
        #expect(draft.mood == .irritable)
        #expect(draft.energyLevel == 2)
        #expect(draft.notes == "Bereits gestartet")
    }

    @MainActor
    @Test("DayDetailDraft stays empty until the user actually adds content")
    func dayDetailDraftRequiresExplicitContent() {
        var draft = DayDetailDraft()

        #expect(draft.hasContent == false)

        draft.energyLevel = 4
        #expect(draft.hasContent == true)

        draft.energyLevel = nil
        draft.notes = "   "
        #expect(draft.hasContent == false)
    }

    @MainActor
    @Test("DayDetailDraft preserves entry values and builds a period sheet draft")
    func dayDetailDraftMapsToPeriodLogDraft() {
        let entry = CycleEntry(
            date: makeDate(year: 2026, month: 3, day: 20),
            flowRaw: FlowIntensity.light.rawValue,
            symptomsRaw: [Symptom.cramps.rawValue, Symptom.nausea.rawValue],
            moodRaw: Mood.calm.rawValue,
            energyLevel: 5,
            notes: "  Mit Notiz  "
        )

        let draft = DayDetailDraft(entry: entry)
        let periodDraft = draft.periodLogDraft(on: makeDate(year: 2026, month: 3, day: 20))

        #expect(draft.flow == .light)
        #expect(draft.symptoms == Set([.cramps, .nausea]))
        #expect(draft.mood == .calm)
        #expect(draft.energyLevel == 5)
        #expect(draft.notes == "  Mit Notiz  ")
        #expect(periodDraft.flow == .light)
        #expect(periodDraft.symptoms == Set([.cramps, .nausea]))
        #expect(periodDraft.mood == .calm)
        #expect(periodDraft.energyLevel == 5)
        #expect(periodDraft.notes == "Mit Notiz")
    }

    @MainActor
    @Test("TodayViewModel promotes push when power window and personal performance signals align")
    func todayViewModelPromotesPushWithPersonalSignals() {
        let viewModel = TodayViewModel()
        let today = Calendar.current.startOfDay(for: Date())
        let settings = makeBodyWeightSettings(
            lastPeriodStartDate: Calendar.current.date(byAdding: .day, value: -11, to: today)!
        )
        let workouts = [
            WorkoutEntry(cycleDay: 11, phaseRaw: CyclePhase.follicular.rawValue, isPR: true, feelRaw: WorkoutFeel.strong.rawValue),
            WorkoutEntry(cycleDay: 12, phaseRaw: CyclePhase.follicular.rawValue, isPR: true, feelRaw: WorkoutFeel.strong.rawValue),
            WorkoutEntry(cycleDay: 14, phaseRaw: CyclePhase.follicular.rawValue, isPR: true, feelRaw: WorkoutFeel.strong.rawValue),
        ]

        viewModel.update(
            settings: settings,
            records: [],
            entries: [],
            workouts: workouts
        )

        let decision = try? #require(viewModel.dailyDecision)
        #expect(decision?.kind == .push)
        #expect(decision?.isPersonalized == true)
        #expect(decision?.supportingSignals.contains(where: { $0.text.contains("Power") }) == true)
        #expect(viewModel.heroSummaryText == TodayViewModel.DailyDecision.Kind.push.heroSummary)
    }

    @MainActor
    @Test("TodayViewModel recommends recovery for luteal strain and retention context")
    func todayViewModelRecommendsRecoveryForLutealStrain() {
        let viewModel = TodayViewModel()
        let today = Calendar.current.startOfDay(for: Date())
        let settings = makeBodyWeightSettings(
            lastPeriodStartDate: Calendar.current.date(byAdding: .day, value: -21, to: today)!
        )
        let workouts = [
            WorkoutEntry(cycleDay: 20, phaseRaw: CyclePhase.luteal.rawValue, rpe: 9),
            WorkoutEntry(cycleDay: 21, phaseRaw: CyclePhase.luteal.rawValue, rpe: 9),
            WorkoutEntry(cycleDay: 22, phaseRaw: CyclePhase.luteal.rawValue, rpe: 8),
            WorkoutEntry(cycleDay: 7, phaseRaw: CyclePhase.follicular.rawValue, rpe: 4),
            WorkoutEntry(cycleDay: 8, phaseRaw: CyclePhase.follicular.rawValue, rpe: 4),
            WorkoutEntry(cycleDay: 9, phaseRaw: CyclePhase.follicular.rawValue, rpe: 5),
            WorkoutEntry(cycleDay: 11, phaseRaw: CyclePhase.follicular.rawValue, rpe: 4),
            WorkoutEntry(cycleDay: 15, phaseRaw: CyclePhase.ovulation.rawValue, rpe: 5),
        ]
        let metrics = [
            BodyMetric(
                date: Calendar.current.date(byAdding: .day, value: -1, to: today)!,
                weight: 65.0,
                isBloated: true,
                sourceRaw: BodyMetricSource.manual.rawValue,
                phaseRaw: CyclePhase.luteal.rawValue,
                cycleDay: 22
            ),
            BodyMetric(
                date: Calendar.current.date(byAdding: .day, value: -6, to: today)!,
                weight: 64.2,
                sourceRaw: BodyMetricSource.appleHealth.rawValue,
                phaseRaw: CyclePhase.follicular.rawValue,
                cycleDay: 17
            ),
        ]

        viewModel.update(
            settings: settings,
            records: [],
            entries: [],
            workouts: workouts,
            metrics: metrics
        )

        let decision = try? #require(viewModel.dailyDecision)
        #expect(decision?.kind == .recovery)
        #expect(decision?.isPersonalized == true)
        #expect(decision?.supportingSignals.contains(where: { $0.text.contains("Bloating") || $0.text.contains("Gewichts") }) == true)
    }

    @MainActor
    @Test("TodayViewModel falls back to moderate guidance when personal data is thin")
    func todayViewModelFallsBackToModerateGuidance() {
        let viewModel = TodayViewModel()
        let today = Calendar.current.startOfDay(for: Date())
        let settings = makeBodyWeightSettings(
            lastPeriodStartDate: Calendar.current.date(byAdding: .day, value: -7, to: today)!
        )

        viewModel.update(
            settings: settings,
            records: [],
            entries: []
        )

        let decision = try? #require(viewModel.dailyDecision)
        #expect(decision?.kind == .moderate)
        #expect(decision?.isPersonalized == false)
        #expect(decision?.sourceLabel.contains("Phase") == true)
    }

    @MainActor
    private func makeBodyMetricContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(for: BodyMetric.self, configurations: configuration)
    }

    @MainActor
    private func fetchBodyMetrics(from modelContext: ModelContext) throws -> [BodyMetric] {
        let descriptor = FetchDescriptor<BodyMetric>(
            sortBy: [SortDescriptor(\BodyMetric.date)]
        )
        return try modelContext.fetch(descriptor)
    }

    private func makeBodyWeightSettings(lastPeriodStartDate: Date) -> CycleSettings {
        let settings = CycleSettings(manualCycleLength: 28, manualPeriodDuration: 5)
        settings.calculationMode = .manual
        settings.lastPeriodStartDate = lastPeriodStartDate
        return settings
    }

    private func makeDate(year: Int, month: Int, day: Int) -> Date {
        let calendar = Calendar(identifier: .gregorian)
        let components = DateComponents(
            calendar: calendar,
            timeZone: TimeZone(secondsFromGMT: 0),
            year: year,
            month: month,
            day: day,
            hour: 12
        )
        return components.date!
    }
}

private extension Array {
    var onlyElement: Element? {
        count == 1 ? first : nil
    }
}
