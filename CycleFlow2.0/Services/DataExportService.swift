import Foundation
import SwiftData

struct DataExportService {
    struct ExportWarningCopy {
        let title: String
        let message: String
        let confirmTitle: String
        let cancelTitle: String
    }

    enum ExportError: LocalizedError {
        case encodingFailed
        case writeFailed(underlying: Error)

        var errorDescription: String? {
            switch self {
            case .encodingFailed:
                return String(localized: "settings.export.error.encoding")
            case let .writeFailed(underlying):
                return String(
                    format: String(localized: "settings.export.error.write"),
                    locale: .current,
                    underlying.localizedDescription
                )
            }
        }
    }

    private struct ExportRow {
        let date: Date
        let kindOrder: Int
        let values: [String]
    }

    private let calculator: CycleCalculator
    private let calendar: Calendar
    private let numberLocale = Locale(identifier: "en_US_POSIX")

    init(
        calculator: CycleCalculator = CycleCalculator(),
        calendar: Calendar = .current
    ) {
        self.calculator = calculator
        self.calendar = calendar
    }

    var warningCopy: ExportWarningCopy {
        ExportWarningCopy(
            title: String(localized: "settings.exportData.warning.title"),
            message: String(localized: "settings.exportData.warning.body"),
            confirmTitle: String(localized: "settings.exportData.warning.confirm"),
            cancelTitle: String(localized: "settings.exportData.warning.cancel")
        )
    }

    func makeCSV(
        modelContext: ModelContext,
        settings: CycleSettings
    ) throws -> String {
        let entries = try modelContext.fetch(
            FetchDescriptor<CycleEntry>(
                sortBy: [SortDescriptor(\.date)]
            )
        )
        let workouts = try modelContext.fetch(
            FetchDescriptor<WorkoutEntry>(
                sortBy: [SortDescriptor(\.date)]
            )
        )
        let metrics = try modelContext.fetch(
            FetchDescriptor<BodyMetric>(
                sortBy: [SortDescriptor(\.date)]
            )
        )
        let records = try modelContext.fetch(
            FetchDescriptor<CycleRecord>(
                sortBy: [SortDescriptor(\.startDate)]
            )
        )

        let effectiveCycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let effectivePeriodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)

        var rows: [ExportRow] = []

        rows.append(
            contentsOf: records.map { record in
                ExportRow(
                    date: normalized(record.startDate),
                    kindOrder: 0,
                    values: makeCycleRecordRow(record)
                )
            }
        )

        rows.append(
            contentsOf: entries.map { entry in
                let context = cycleContext(
                    for: entry.date,
                    settings: settings,
                    records: records,
                    effectiveCycleLength: effectiveCycleLength,
                    effectivePeriodDuration: effectivePeriodDuration
                )

                return ExportRow(
                    date: normalized(entry.date),
                    kindOrder: 1,
                    values: [
                        formattedDate(entry.date),
                        context.phase?.localizedName ?? "",
                        context.cycleDay.map(String.init) ?? "",
                        entry.flow?.localizedName ?? "",
                        entry.symptoms.map(\.localizedName).joined(separator: "; "),
                        entry.mood?.localizedName ?? "",
                        entry.energyLevel.map(String.init) ?? "",
                        "",
                        "",
                        "",
                        "",
                        "",
                        "",
                        "",
                        entry.notes ?? "",
                    ]
                )
            }
        )

        rows.append(
            contentsOf: workouts.map { workout in
                ExportRow(
                    date: normalized(workout.date),
                    kindOrder: 2,
                    values: [
                        formattedDate(workout.date),
                        workout.phase.localizedName,
                        String(workout.cycleDay),
                        "",
                        "",
                        "",
                        "",
                        localizedWorkoutType(for: workout),
                        formattedMinutes(workout.durationSeconds),
                        workout.rpe.map(String.init) ?? "",
                        localizedWorkoutFeel(for: workout),
                        formattedPR(for: workout),
                        "",
                        "",
                        workout.notes ?? "",
                    ]
                )
            }
        )

        rows.append(
            contentsOf: metrics.map { metric in
                let context = metricContext(
                    for: metric,
                    settings: settings,
                    records: records,
                    effectiveCycleLength: effectiveCycleLength,
                    effectivePeriodDuration: effectivePeriodDuration
                )

                return ExportRow(
                    date: normalized(metric.date),
                    kindOrder: 3,
                    values: [
                        formattedDate(metric.date),
                        context.phase?.localizedName ?? "",
                        context.cycleDay.map(String.init) ?? "",
                        "",
                        "",
                        "",
                        "",
                        "",
                        "",
                        "",
                        "",
                        "",
                        formattedNumber(metric.weight) ?? "",
                        metric.isBloated ? "Ja" : "Nein",
                        metric.notes ?? "",
                    ]
                )
            }
        )

        let header = [
            "Datum",
            "Phase",
            "Zyklustag",
            "Flow",
            "Symptome",
            "Stimmung",
            "Energie",
            "Workout-Typ",
            "Dauer",
            "RPE",
            "Feel",
            "PR",
            "Gewicht",
            "Bloating",
            "Notizen",
        ]

        let sortedRows = rows.sorted { lhs, rhs in
            if lhs.date != rhs.date {
                return lhs.date < rhs.date
            }

            if lhs.kindOrder != rhs.kindOrder {
                return lhs.kindOrder < rhs.kindOrder
            }

            return lhs.values.lexicographicallyPrecedes(rhs.values)
        }

        let lines = [header] + sortedRows.map(\.values)
        return lines
            .map { row in
                row.map(escapedCSVField).joined(separator: ",")
            }
            .joined(separator: "\n")
    }

    func exportFileURL(
        modelContext: ModelContext,
        settings: CycleSettings
    ) throws -> URL {
        let csv = try makeCSV(modelContext: modelContext, settings: settings)
        guard let csvData = csv.data(using: .utf8) else {
            throw ExportError.encodingFailed
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(exportFileName())

        do {
            let bom = Data([0xEF, 0xBB, 0xBF])
            try (bom + csvData).write(to: url, options: .atomic)
            return url
        } catch {
            throw ExportError.writeFailed(underlying: error)
        }
    }

    private func makeCycleRecordRow(_ record: CycleRecord) -> [String] {
        [
            formattedDate(record.startDate),
            CyclePhase.menstruation.localizedName,
            "1",
            "",
            "",
            "",
            "",
            "",
            "",
            "",
            "",
            "",
            "",
            "",
            cycleRecordSummary(for: record),
        ]
    }

    private func metricContext(
        for metric: BodyMetric,
        settings: CycleSettings,
        records: [CycleRecord],
        effectiveCycleLength: Int,
        effectivePeriodDuration: Int
    ) -> (phase: CyclePhase?, cycleDay: Int?) {
        if let phase = metric.phase, let cycleDay = metric.cycleDay {
            return (phase, cycleDay)
        }

        return cycleContext(
            for: metric.date,
            settings: settings,
            records: records,
            effectiveCycleLength: effectiveCycleLength,
            effectivePeriodDuration: effectivePeriodDuration
        )
    }

    private func cycleContext(
        for date: Date,
        settings: CycleSettings,
        records: [CycleRecord],
        effectiveCycleLength: Int,
        effectivePeriodDuration: Int
    ) -> (phase: CyclePhase?, cycleDay: Int?) {
        let normalizedDate = normalized(date)
        let normalizedRecords = records.sorted {
            normalized($0.startDate) < normalized($1.startDate)
        }

        if let recordIndex = normalizedRecords.lastIndex(where: { normalized($0.startDate) <= normalizedDate }) {
            let activeRecord = normalizedRecords[recordIndex]
            let startDate = normalized(activeRecord.startDate)
            let nextStartDate = normalizedRecords[safe: recordIndex + 1].map { normalized($0.startDate) }
            let cycleLength = nextStartDate
                .map { dayDistance(from: startDate, to: $0) }
                .flatMap(validatedCycleLength(_:))
                ?? effectiveCycleLength
            let periodDuration = validatedPeriodDuration(activeRecord.periodDuration) ?? effectivePeriodDuration
            let cycleDay = calculator.cycleDay(
                from: startDate,
                cycleLength: cycleLength,
                referenceDate: normalizedDate
            )

            return (
                calculator.phase(
                    cycleDay: cycleDay,
                    periodDuration: periodDuration,
                    cycleLength: cycleLength
                ),
                cycleDay
            )
        }

        let fallbackCycleDay = calculator.cycleDay(
            from: settings.lastPeriodStartDate,
            cycleLength: effectiveCycleLength,
            referenceDate: normalizedDate
        )

        return (
            calculator.phase(
                cycleDay: fallbackCycleDay,
                periodDuration: effectivePeriodDuration,
                cycleLength: effectiveCycleLength
            ),
            fallbackCycleDay
        )
    }

    private func validatedCycleLength(_ value: Int) -> Int? {
        guard (21...45).contains(value) else {
            return nil
        }

        return value
    }

    private func validatedPeriodDuration(_ value: Int) -> Int? {
        guard (1...14).contains(value) else {
            return nil
        }

        return value
    }

    private func localizedWorkoutType(for workout: WorkoutEntry) -> String {
        WorkoutType(rawValue: workout.workoutType)?.localizedName ?? workout.workoutType
    }

    private func localizedWorkoutFeel(for workout: WorkoutEntry) -> String {
        guard let feelRaw = workout.feelRaw else {
            return ""
        }

        return WorkoutFeel(rawValue: feelRaw)?.localizedName ?? feelRaw
    }

    private func formattedPR(for workout: WorkoutEntry) -> String {
        guard workout.isPR else {
            return ""
        }

        if let value = formattedNumber(workout.prValue), let unit = workout.prUnit, unit.isEmpty == false {
            return "\(value) \(unit)"
        }

        if let value = formattedNumber(workout.prValue) {
            return value
        }

        return "Ja"
    }

    private func cycleRecordSummary(for record: CycleRecord) -> String {
        let endDate = record.endDate.map(formattedDate) ?? "-"
        let cycleLength = record.calculatedLength.map(String.init) ?? "-"

        return "Zyklusdatensatz: Ende=\(endDate); Zykluslaenge=\(cycleLength); Periodendauer=\(record.periodDuration); Quelle=\(record.source)"
    }

    private func formattedDate(_ date: Date) -> String {
        normalized(date).formatted(
            .dateTime
                .year(.defaultDigits)
                .month(.twoDigits)
                .day(.twoDigits)
                .locale(numberLocale)
        )
    }

    private func formattedMinutes(_ durationSeconds: Double) -> String {
        guard durationSeconds > 0 else {
            return ""
        }

        let minutes = durationSeconds / 60
        if minutes.rounded(.towardZero) == minutes {
            return String(Int(minutes))
        }

        return minutes.formatted(
            .number
                .precision(.fractionLength(0...1))
                .locale(numberLocale)
        )
    }

    private func formattedNumber(_ value: Double?) -> String? {
        guard let value else {
            return nil
        }

        return value.formatted(
            .number
                .precision(.fractionLength(0...2))
                .locale(numberLocale)
        )
    }

    private func escapedCSVField(_ field: String) -> String {
        let escaped = field.replacingOccurrences(of: "\"", with: "\"\"")

        if escaped.contains(",") || escaped.contains("\n") || escaped.contains("\r") || escaped.contains("\"") {
            return "\"\(escaped)\""
        }

        return escaped
    }

    private func exportFileName() -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: Date())
        let year = components.year ?? 0
        let month = components.month ?? 0
        let day = components.day ?? 0
        let dateStamp = String(
            format: "%04d-%02d-%02d",
            locale: numberLocale,
            year,
            month,
            day
        )
        return "cycleflow-export-\(dateStamp).csv"
    }

    private func normalized(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    private func dayDistance(from startDate: Date, to endDate: Date) -> Int {
        calendar.dateComponents(
            [.day],
            from: normalized(startDate),
            to: normalized(endDate)
        ).day ?? 0
    }
}

private extension Collection {
    subscript(safe index: Index) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}
