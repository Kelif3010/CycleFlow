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
        let isPredictedOvulation: Bool

        var id: Date { date }
    }

    private let calculator = CycleCalculator()
    var monthAnchor: Date = Date()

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

    func days(for settings: CycleSettings, records: [CycleRecord], entries: [CycleEntry]) -> [CalendarDay] {
        let calendar = Calendar.current
        let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: monthAnchor)) ?? monthAnchor
        let firstWeekdayIndex = calendar.component(.weekday, from: monthStart)
        let leadingDays = (firstWeekdayIndex - calendar.firstWeekday + 7) % 7
        let gridStart = calendar.date(byAdding: .day, value: -leadingDays, to: monthStart) ?? monthStart
        let entriesByDay = Dictionary(
            uniqueKeysWithValues: entries.map { entry in
                (calendar.startOfDay(for: entry.date), entry)
            }
        )

        return (0..<42).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: gridStart) else {
                return nil
            }

            let cycleDay = calculator.cycleDay(
                from: settings.lastPeriodStartDate,
                cycleLength: cycleLength,
                referenceDate: date
            )
            let phase = calculator.phase(
                cycleDay: cycleDay,
                periodDuration: periodDuration,
                cycleLength: cycleLength
            )
            let trackedEntry = entriesByDay[calendar.startOfDay(for: date)]
            let hasTrackedFlow = trackedEntry?.flow != nil
            let displayPhase: CyclePhase = hasTrackedFlow ? .menstruation : phase
            let today = calendar.isDateInToday(date)
            let isCurrentMonth = calendar.isDate(date, equalTo: monthAnchor, toGranularity: .month)

            return CalendarDay(
                date: date,
                dayNumber: calendar.component(.day, from: date),
                cycleDay: cycleDay,
                isCurrentMonth: isCurrentMonth,
                phase: displayPhase,
                isToday: today,
                hasTrackedFlow: hasTrackedFlow,
                isPredictedPeriodStart: cycleDay == 1 && date >= calendar.startOfDay(for: .now) && !hasTrackedFlow,
                isPredictedOvulation: cycleDay == cycleLength - 14 && date >= calendar.startOfDay(for: .now)
            )
        }
    }
}
