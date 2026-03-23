import Foundation
import SwiftData

struct PeriodTrackingReconciler {
    private let calendar = Calendar.current
    private let samePeriodGapLimit = 2
    private let validCycleLengthRange = 21...45
    private let validPeriodDurationRange = 1...14

    private struct PeriodRun {
        let start: Date
        let end: Date
    }

    @discardableResult
    func upsertEntry(
        on date: Date,
        modelContext: ModelContext,
        configure: (CycleEntry) -> Void
    ) throws -> CycleEntry {
        let normalizedDate = calendar.startOfDay(for: date)
        let sameDayEntries = try entries(on: normalizedDate, modelContext: modelContext)
        let primaryEntry = materializedPrimaryEntry(
            from: sameDayEntries,
            normalizedDate: normalizedDate,
            modelContext: modelContext
        )

        configure(primaryEntry)
        primaryEntry.date = normalizedDate
        primaryEntry.updatedAt = Date()

        return primaryEntry
    }

    func reconcileManualRecordState(
        for entry: CycleEntry,
        settings: CycleSettings,
        records: [CycleRecord],
        modelContext: ModelContext
    ) -> Bool {
        guard entry.flow != nil else {
            return false
        }

        let normalizedEntryDate = calendar.startOfDay(for: entry.date)
        let sortedRecords = records.sorted { $0.startDate > $1.startDate }

        guard let mostRecentRecord = sortedRecords.first else {
            insertNewRecord(
                at: normalizedEntryDate,
                settings: settings,
                modelContext: modelContext
            )
            return true
        }

        let normalizedRecordStart = calendar.startOfDay(for: mostRecentRecord.startDate)
        let normalizedRecordEnd = calendar.startOfDay(for: mostRecentRecord.endDate ?? mostRecentRecord.startDate)

        if normalizedEntryDate < normalizedRecordStart {
            mostRecentRecord.startDate = normalizedEntryDate
            mostRecentRecord.endDate = max(normalizedRecordEnd, normalizedEntryDate)
            mostRecentRecord.periodDuration = periodDuration(
                startDate: normalizedEntryDate,
                endDate: mostRecentRecord.endDate ?? normalizedEntryDate
            )
            settings.lastPeriodStartDate = normalizedEntryDate
            return true
        }

        if normalizedEntryDate <= normalizedRecordEnd {
            mostRecentRecord.endDate = max(normalizedRecordEnd, normalizedEntryDate)
            mostRecentRecord.periodDuration = periodDuration(
                startDate: normalizedRecordStart,
                endDate: mostRecentRecord.endDate ?? normalizedEntryDate
            )
            return false
        }

        let gapFromCurrentEnd = dayGap(from: normalizedRecordEnd, to: normalizedEntryDate)
        let totalDuration = periodDuration(
            startDate: normalizedRecordStart,
            endDate: normalizedEntryDate
        )

        if gapFromCurrentEnd <= samePeriodGapLimit,
           validPeriodDurationRange.contains(totalDuration) {
            mostRecentRecord.endDate = normalizedEntryDate
            mostRecentRecord.periodDuration = totalDuration
            return false
        }

        let cycleLength = dayGap(from: normalizedRecordStart, to: normalizedEntryDate)
        if validCycleLengthRange.contains(cycleLength) {
            mostRecentRecord.calculatedLength = cycleLength
        }

        insertNewRecord(
            at: normalizedEntryDate,
            settings: settings,
            modelContext: modelContext
        )
        return true
    }

    @discardableResult
    func rebuildPredictionGroundTruth(
        settings: CycleSettings,
        modelContext: ModelContext,
        triggeringDate: Date? = nil,
        periodGapLimit: Int? = nil
    ) -> Bool {
        PredictionDebug.measure(
            "PeriodTrackingReconciler.rebuildPredictionGroundTruth",
            metadata: [
                "triggeringDate": triggeringDate?.formatted(.dateTime.year().month().day()) ?? "-",
                "periodGapLimit": "\(periodGapLimit ?? samePeriodGapLimit)",
            ]
        ) {
            let previousAnchor = calendar.startOfDay(for: settings.lastPeriodStartDate)
            let effectiveGapLimit = periodGapLimit ?? samePeriodGapLimit
            let allEntries = (try? entries(modelContext: modelContext)) ?? []
            let allRecords = (try? records(modelContext: modelContext)) ?? []
            let nonSeedRecords = allRecords.filter { $0.isSeed == false }
            let existingSourceByStartDate = Dictionary(
                nonSeedRecords.map {
                    (calendar.startOfDay(for: $0.startDate), $0.source)
                },
                uniquingKeysWith: { current, _ in current }
            )

            for record in nonSeedRecords {
                modelContext.delete(record)
            }

            let periodFlowDates = Array(
                Set(
                    allEntries.compactMap { entry -> Date? in
                        guard entry.countsAsPeriodFlow else {
                            return nil
                        }

                        return calendar.startOfDay(for: entry.date)
                    }
                )
            )
            .sorted()

            guard periodFlowDates.isEmpty == false else {
                let fallbackAnchor = fallbackAnchorDate(
                    settings: settings,
                    records: allRecords
                )
                settings.lastPeriodStartDate = fallbackAnchor
                PredictionDebug.event(
                    "rebuild.triggered",
                    metadata: [
                        "reason": "noPeriodFlowDates",
                        "entries": "\(allEntries.count)",
                        "records": "\(allRecords.count)",
                        "previousAnchor": previousAnchor.formatted(.dateTime.year().month().day()),
                        "activeAnchor": fallbackAnchor.formatted(.dateTime.year().month().day()),
                    ],
                    logger: PredictionLog.prediction,
                    level: .notice
                )
                PredictionDebug.snapshot(
                    source: "PeriodTrackingReconciler.rebuild.empty",
                    settings: settings,
                    records: allRecords
                )
                return false
            }

            let runs = periodRuns(from: periodFlowDates, gapLimit: effectiveGapLimit)

            for (index, run) in runs.enumerated() {
                let nextStartDate = runs.indices.contains(index + 1) ? runs[index + 1].start : nil
                let cycleLength = nextStartDate.map { dayGap(from: run.start, to: $0) }
                let normalizedStartDate = calendar.startOfDay(for: run.start)

                modelContext.insert(
                    CycleRecord(
                        startDate: normalizedStartDate,
                        endDate: run.end,
                        calculatedLength: cycleLength.flatMap { validCycleLengthRange.contains($0) ? $0 : nil },
                        periodDuration: periodDuration(startDate: run.start, endDate: run.end),
                        source: existingSourceByStartDate[normalizedStartDate] ?? "manual"
                    )
                )
            }

            if let latestRunStart = runs.last?.start {
                settings.lastPeriodStartDate = latestRunStart
            }

            let rebuiltRecords = (try? records(modelContext: modelContext)) ?? allRecords
            PredictionDebug.event(
                "rebuild.triggered",
                metadata: [
                    "entries": "\(allEntries.count)",
                    "periodFlowDates": "\(periodFlowDates.count)",
                    "runs": "\(runs.count)",
                    "previousAnchor": previousAnchor.formatted(.dateTime.year().month().day()),
                    "activeAnchor": calendar.startOfDay(for: settings.lastPeriodStartDate).formatted(.dateTime.year().month().day()),
                    "triggeringDate": triggeringDate?.formatted(.dateTime.year().month().day()) ?? "-",
                ],
                logger: PredictionLog.prediction,
                level: .info
            )
            PredictionDebug.snapshot(
                source: "PeriodTrackingReconciler.rebuild",
                settings: settings,
                records: rebuiltRecords
            )

            guard let triggeringDate else {
                return false
            }

            let normalizedTriggeringDate = calendar.startOfDay(for: triggeringDate)
            return runs.contains { $0.start == normalizedTriggeringDate }
        }
    }

    @MainActor
    static func entriesByDay(
        _ entries: [CycleEntry],
        calendar: Calendar = .current
    ) -> [Date: CycleEntry] {
        Dictionary(
            entries.map { entry in
                (calendar.startOfDay(for: entry.date), entry)
            },
            uniquingKeysWith: preferredEntry
        )
    }

    private func entries(
        on normalizedDate: Date,
        modelContext: ModelContext
    ) throws -> [CycleEntry] {
        let nextDay = calendar.date(byAdding: .day, value: 1, to: normalizedDate) ?? normalizedDate
        let descriptor = FetchDescriptor<CycleEntry>(
            predicate: #Predicate<CycleEntry> { entry in
                entry.date >= normalizedDate && entry.date < nextDay
            },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor)
    }

    private func entries(modelContext: ModelContext) throws -> [CycleEntry] {
        try modelContext.fetch(
            FetchDescriptor<CycleEntry>(
                sortBy: [SortDescriptor(\.date)]
            )
        )
    }

    private func records(modelContext: ModelContext) throws -> [CycleRecord] {
        try modelContext.fetch(
            FetchDescriptor<CycleRecord>(
                sortBy: [SortDescriptor(\.startDate)]
            )
        )
    }

    private func materializedPrimaryEntry(
        from entries: [CycleEntry],
        normalizedDate: Date,
        modelContext: ModelContext
    ) -> CycleEntry {
        guard let firstEntry = entries.first else {
            let entry = CycleEntry(date: normalizedDate)
            entry.createdAt = Date()
            entry.updatedAt = Date()
            modelContext.insert(entry)
            return entry
        }

        var primaryEntry = firstEntry
        for candidate in entries.dropFirst() {
            primaryEntry = Self.preferredEntry(primaryEntry, candidate)
        }

        for duplicateEntry in entries where duplicateEntry.id != primaryEntry.id {
            mergeContents(from: duplicateEntry, into: primaryEntry)
            modelContext.delete(duplicateEntry)
        }

        return primaryEntry
    }

    private func insertNewRecord(
        at normalizedEntryDate: Date,
        settings: CycleSettings,
        modelContext: ModelContext
    ) {
        settings.lastPeriodStartDate = normalizedEntryDate
        modelContext.insert(
            CycleRecord(
                startDate: normalizedEntryDate,
                endDate: normalizedEntryDate,
                calculatedLength: nil,
                periodDuration: 1,
                source: "manual"
            )
        )
    }

    private func fallbackAnchorDate(
        settings: CycleSettings,
        records: [CycleRecord]
    ) -> Date {
        if let seedAnchor = records
            .filter(\.isSeed)
            .map({ calendar.startOfDay(for: $0.startDate) })
            .max() {
            return seedAnchor
        }

        return calendar.startOfDay(for: settings.createdAt)
    }

    private func periodDuration(startDate: Date, endDate: Date) -> Int {
        let rawDuration = (calendar.dateComponents([.day], from: startDate, to: endDate).day ?? 0) + 1
        return min(validPeriodDurationRange.upperBound, max(validPeriodDurationRange.lowerBound, rawDuration))
    }

    private func dayGap(from startDate: Date, to endDate: Date) -> Int {
        calendar.dateComponents([.day], from: startDate, to: endDate).day ?? 0
    }

    private func periodRuns(from periodFlowDates: [Date], gapLimit: Int) -> [PeriodRun] {
        guard let firstDate = periodFlowDates.first else {
            return []
        }

        let maxRunDuration = validPeriodDurationRange.upperBound

        var runs: [PeriodRun] = []
        var currentStart = firstDate
        var currentEnd = firstDate

        for date in periodFlowDates.dropFirst() {
            let gap = dayGap(from: currentEnd, to: date)
            let runLength = dayGap(from: currentStart, to: date) + 1

            if gap <= gapLimit, runLength <= maxRunDuration {
                currentEnd = date
            } else {
                runs.append(PeriodRun(start: currentStart, end: currentEnd))
                currentStart = date
                currentEnd = date
            }
        }

        runs.append(PeriodRun(start: currentStart, end: currentEnd))
        return runs
    }

    private func mergeContents(from source: CycleEntry, into target: CycleEntry) {
        target.flow = strongerFlow(current: target.flow, incoming: source.flow)

        if source.symptoms.isEmpty == false {
            target.symptoms = Array(Set(target.symptoms).union(source.symptoms))
                .sorted { $0.localizedName < $1.localizedName }
        }

        if target.mood == nil {
            target.mood = source.mood
        }

        if target.energyLevel == nil {
            target.energyLevel = source.energyLevel
        }

        if let mergedNotes = mergedNotes(target.notes, source.notes) {
            target.notes = mergedNotes
        }

        target.updatedAt = max(target.updatedAt, source.updatedAt)
    }

    private func strongerFlow(current: FlowIntensity?, incoming: FlowIntensity?) -> FlowIntensity? {
        guard let incoming else {
            return current
        }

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

    private func mergedNotes(_ lhs: String?, _ rhs: String?) -> String? {
        let segments = [lhs, rhs]
            .compactMap { note in
                note?
                    .split(separator: "•")
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            }
            .flatMap { $0 }
            .reduce(into: [String]()) { partialResult, note in
                guard note.isEmpty == false else {
                    return
                }

                if partialResult.contains(where: { $0.localizedCaseInsensitiveCompare(note) == .orderedSame }) == false {
                    partialResult.append(note)
                }
            }

        guard segments.isEmpty == false else {
            return nil
        }

        return segments.joined(separator: " • ")
    }

    @MainActor
    private static func preferredEntry(_ lhs: CycleEntry, _ rhs: CycleEntry) -> CycleEntry {
        let lhsScore = contentScore(for: lhs)
        let rhsScore = contentScore(for: rhs)

        if lhsScore != rhsScore {
            return lhsScore > rhsScore ? lhs : rhs
        }

        if lhs.updatedAt != rhs.updatedAt {
            return lhs.updatedAt > rhs.updatedAt ? lhs : rhs
        }

        return lhs.createdAt <= rhs.createdAt ? lhs : rhs
    }

    @MainActor
    private static func contentScore(for entry: CycleEntry) -> Int {
        var score = 0

        if entry.flow != nil {
            score += 100
        }

        score += entry.symptoms.count * 10

        if entry.mood != nil {
            score += 5
        }

        if entry.energyLevel != nil {
            score += 5
        }

        if let notes = entry.notes?.trimmingCharacters(in: .whitespacesAndNewlines),
           notes.isEmpty == false {
            score += 5
        }

        return score
    }
}
