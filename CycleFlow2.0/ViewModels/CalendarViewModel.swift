import Foundation
import Observation

@MainActor
@Observable
final class CalendarViewModel {
    struct CalendarDay: Identifiable {
        let date: Date
        let dayNumber: Int
        let cycleDay: Int
        let isCurrentMonth: Bool
        let phase: CyclePhase
        let isToday: Bool
        let hasTrackedFlow: Bool
        let isPredictedPeriodStart: Bool
        let isPredictedPeriodWindow: Bool
        let isPredictedOvulation: Bool
        let isPredictedOvulationWindow: Bool
        let isPredictedPowerWindow: Bool // P4-12
        let hasWorkout: Bool
        let hasPR: Bool

        var id: Date { date }
    }

    private let calculator = CycleCalculator()
    var monthAnchor: Date = Date()
    /// Cache to avoid recomputing all 42 calendar cells on every SwiftData change notification.
    private var cachedDaysHash: Int?
    private var cachedDays: [CalendarDay] = []

    var monthTitle: String {
        monthAnchor.formatted(.dateTime.month(.wide).year())
    }

    var weekdaySymbols: [String] {
        let calendar = Calendar.current
        let symbols = calendar.shortStandaloneWeekdaySymbols
        let shift = calendar.firstWeekday - 1
        return Array(symbols[shift...]) + Array(symbols[..<shift])
    }

    func goToPreviousMonth() {
        monthAnchor = Calendar.current.date(byAdding: .month, value: -1, to: monthAnchor) ?? monthAnchor
    }

    func goToNextMonth() {
        monthAnchor = Calendar.current.date(byAdding: .month, value: 1, to: monthAnchor) ?? monthAnchor
    }

    func jumpToToday() {
        monthAnchor = Date()
    }

    func days(for settings: CycleSettings, records: [CycleRecord], entries: [CycleEntry], workouts: [WorkoutEntry] = []) -> [CalendarDay] {
        var hasher = Hasher()
        hasher.combine(monthAnchor)
        hasher.combine(settings.dataIntegritySignature)
        hasher.combine(records.count)
        for r in records { hasher.combine(r.predictionStateSignature) }
        hasher.combine(entries.count)
        hasher.combine(workouts.count)
        let inputHash = hasher.finalize()
        if inputHash == cachedDaysHash { return cachedDays }
        cachedDaysHash = inputHash

        let result: [CalendarDay] = PredictionDebug.measure(
            "CalendarViewModel.days",
            metadata: [
                "records": "\(records.count)",
                "entries": "\(entries.count)",
                "month": monthAnchor.formatted(.dateTime.year().month()),
            ]
        ) {
            let calendar = Calendar.current
            let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: monthAnchor)) ?? monthAnchor
            let firstWeekdayIndex = calendar.component(.weekday, from: monthStart)
            let leadingDays = (firstWeekdayIndex - calendar.firstWeekday + 7) % 7
            let gridStart = calendar.date(byAdding: .day, value: -leadingDays, to: monthStart) ?? monthStart
            let entriesByDay = PeriodTrackingReconciler.entriesByDay(entries, calendar: calendar)
            // Workout lookup sets (keyed by startOfDay)
            var workoutDays = Set<Date>()
            var prDays = Set<Date>()
            for w in workouts {
                let day = calendar.startOfDay(for: w.date)
                workoutDays.insert(day)
                if w.isPR { prDays.insert(day) }
            }
            let forecastByDay = Dictionary(
                uniqueKeysWithValues: calculator.forecast(
                    settings: settings,
                    records: records,
                    startDate: gridStart,
                    days: 42
                ).map { ($0.date, $0) }
            )
            let fallbackCycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
            let fallbackPeriodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)

            return (0..<42).compactMap { offset in
                guard let date = calendar.date(byAdding: .day, value: offset, to: gridStart) else {
                    return nil
                }

                let forecastDay = forecastByDay[calendar.startOfDay(for: date)]
                let cycleDay = forecastDay?.cycleDay ?? calculator.cycleDay(
                    from: settings.lastPeriodStartDate,
                    cycleLength: fallbackCycleLength,
                    referenceDate: date
                )
                let phase = forecastDay?.phase ?? calculator.phase(
                    cycleDay: cycleDay,
                    periodDuration: fallbackPeriodDuration,
                    cycleLength: fallbackCycleLength
                )
                let trackedEntry = entriesByDay[calendar.startOfDay(for: date)]
                let hasTrackedFlow = trackedEntry?.flow != nil
                let displayPhase: CyclePhase = hasTrackedFlow ? .menstruation : phase
                let today = calendar.isDateInToday(date)
                let isCurrentMonth = calendar.isDate(date, equalTo: monthAnchor, toGranularity: .month)
                let isFuture = date >= calendar.startOfDay(for: .now)
                let predictedCycleLength = forecastDay?.predictedCycleLength ?? fallbackCycleLength

                let dayKey = calendar.startOfDay(for: date)
                return CalendarDay(
                    date: date,
                    dayNumber: calendar.component(.day, from: date),
                    cycleDay: cycleDay,
                    isCurrentMonth: isCurrentMonth,
                    phase: displayPhase,
                    isToday: today,
                    hasTrackedFlow: hasTrackedFlow,
                    isPredictedPeriodStart: (forecastDay?.isPredictedPeriodStart ?? false) && isFuture && !hasTrackedFlow,
                    isPredictedPeriodWindow: (forecastDay?.isPredictedPeriodWindow ?? false) && isFuture && !hasTrackedFlow,
                    isPredictedOvulation: (forecastDay?.isPredictedOvulation ?? false) && isFuture,
                    isPredictedOvulationWindow: (forecastDay?.isPredictedOvulationWindow ?? false) && isFuture,
                    isPredictedPowerWindow: calculator.isPowerWindow(
                        cycleDay: cycleDay,
                        cycleLength: predictedCycleLength
                    ) && isFuture,
                    hasWorkout: workoutDays.contains(dayKey),
                    hasPR: prDays.contains(dayKey)
                )
            }
        }
        cachedDays = result
        return result
    }
}
