import Foundation
import SwiftData

struct PeriodTrackingReconciler {
    private let calendar = Calendar.current
    private let samePeriodGapLimit = 6
    private let validCycleLengthRange = 21...45
    private let validPeriodDurationRange = 1...14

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
    ) {
        guard entry.flow != nil else {
            return
        }

        let normalizedEntryDate = calendar.startOfDay(for: entry.date)
        let sortedRecords = records.sorted { $0.startDate > $1.startDate }

        guard let mostRecentRecord = sortedRecords.first else {
            insertNewRecord(
                at: normalizedEntryDate,
                settings: settings,
                modelContext: modelContext
            )
            return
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
            return
        }

        if normalizedEntryDate <= normalizedRecordEnd {
            mostRecentRecord.endDate = max(normalizedRecordEnd, normalizedEntryDate)
            mostRecentRecord.periodDuration = periodDuration(
                startDate: normalizedRecordStart,
                endDate: mostRecentRecord.endDate ?? normalizedEntryDate
            )
            return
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
            return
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
    }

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

    private func periodDuration(startDate: Date, endDate: Date) -> Int {
        let rawDuration = (calendar.dateComponents([.day], from: startDate, to: endDate).day ?? 0) + 1
        return min(validPeriodDurationRange.upperBound, max(validPeriodDurationRange.lowerBound, rawDuration))
    }

    private func dayGap(from startDate: Date, to endDate: Date) -> Int {
        calendar.dateComponents([.day], from: startDate, to: endDate).day ?? 0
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
