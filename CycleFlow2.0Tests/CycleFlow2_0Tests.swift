import Foundation
import Testing
@testable import CycleFlow2_0

@Suite("CycleCalculator")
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

    @Test("adaptiveCycleLength uses only the most recent six valid cycles")
    func adaptiveCycleLengthUsesOnlyMostRecentSixCycles() {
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

        #expect(length == 29)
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

        #expect(length == 30)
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

        #expect(length == 29)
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

    @Test("confidence is high for stable cycle lengths")
    func confidenceIsHighForStableHistory() {
        let records = [
            makeRecord(length: 28),
            makeRecord(length: 29),
            makeRecord(length: 28),
            makeRecord(length: 29),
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

    @Test("forecast marks predicted ovulation on the cycleLength minus 14 day")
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

        #expect(ovulationDay.cycleDay == 14)
        #expect(ovulationDay.phase == .follicular)
        #expect(calendar.dateComponents([.day], from: today, to: ovulationDay.date).day == 13)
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
        #expect(calculator.daysUntilOvulation(currentCycleDay: 10, cycleLength: 28) == 4)
        #expect(calculator.daysUntilOvulation(currentCycleDay: 14, cycleLength: 28) == 0)
        #expect(calculator.daysUntilOvulation(currentCycleDay: 16, cycleLength: 28) == 26)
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
