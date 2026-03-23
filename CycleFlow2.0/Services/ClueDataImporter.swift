import Foundation
import SwiftData

struct ClueDataImporter {
    enum ImportError: LocalizedError {
        case inaccessibleFile
        case invalidJSON

        var errorDescription: String? {
            switch self {
            case .inaccessibleFile:
                String(localized: "settings.clueImport.error.file")
            case .invalidJSON:
                String(localized: "settings.clueImport.error.invalid")
            }
        }
    }

    enum ImportAction {
        case create
        case update
    }

    struct EntryCandidate: Identifiable {
        var id: Date { date }
        let date: Date
        let action: ImportAction
        let flow: FlowIntensity?
        let symptoms: [Symptom]
        let mood: Mood?
        let energyLevel: Int?
        let notes: [String]
    }

    struct RecordCandidate: Identifiable {
        var id: Date { startDate }
        let startDate: Date
        let endDate: Date
        let periodDuration: Int
        let calculatedLength: Int?
    }

    struct ImportPreview: Identifiable {
        let id = UUID()
        let sourceFileName: String
        let candidates: [EntryCandidate]
        let recordCandidates: [RecordCandidate]
        let earliestDate: Date?
        let latestDate: Date?
        let suggestedLastPeriodStart: Date?
        let supportedMeasurementCount: Int
        let ignoredMeasurementCount: Int

        var importableCount: Int {
            candidates.count
        }

        var createCount: Int {
            candidates.filter { $0.action == .create }.count
        }

        var updateCount: Int {
            candidates.filter { $0.action == .update }.count
        }
    }

    struct ImportResult {
        let importedEntryCount: Int
        let createdEntryCount: Int
        let updatedEntryCount: Int
        let createdRecordCount: Int
    }

    @MainActor
    func prepareImport(
        from url: URL,
        existingEntries: [CycleEntry],
        existingRecords: [CycleRecord]
    ) throws -> ImportPreview {
        let measurements = try loadMeasurements(from: url)
        let calendar = Calendar.current

        var dayBuilders: [Date: DayBuilder] = [:]
        var supportedMeasurementCount = 0
        var ignoredMeasurementCount = 0

        for measurement in measurements {
            guard let parsedDate = Self.dateFormatter.date(from: measurement.date) else {
                ignoredMeasurementCount += 1
                continue
            }

            let normalizedDate = calendar.startOfDay(for: parsedDate)
            let partialImport = partialImport(for: measurement)

            guard partialImport.isEmpty == false else {
                ignoredMeasurementCount += 1
                continue
            }

            supportedMeasurementCount += 1

            var builder = dayBuilders[normalizedDate] ?? DayBuilder(date: normalizedDate)
            builder.apply(partialImport)
            dayBuilders[normalizedDate] = builder
        }

        let existingEntriesByDate = PeriodTrackingReconciler.entriesByDay(existingEntries, calendar: calendar)

        let candidates = dayBuilders
            .values
            .sorted { $0.date < $1.date }
            .compactMap { builder in
                candidate(from: builder, existingEntry: existingEntriesByDate[builder.date])
            }

        let recordCandidates = makeRecordCandidates(
            from: dayBuilders.values.sorted { $0.date < $1.date },
            existingRecords: existingRecords
        )

        return ImportPreview(
            sourceFileName: url.lastPathComponent,
            candidates: candidates,
            recordCandidates: recordCandidates,
            earliestDate: candidates.first?.date,
            latestDate: candidates.last?.date,
            suggestedLastPeriodStart: recordCandidates.last?.startDate,
            supportedMeasurementCount: supportedMeasurementCount,
            ignoredMeasurementCount: ignoredMeasurementCount
        )
    }

    @MainActor
    func importData(
        modelContext: ModelContext,
        settings: CycleSettings,
        existingEntries: [CycleEntry],
        existingRecords: [CycleRecord],
        preview: ImportPreview
    ) -> ImportResult {
        PredictionDebug.measure(
            "ClueDataImporter.importData",
            metadata: [
                "candidates": "\(preview.candidates.count)",
                "recordCandidates": "\(preview.recordCandidates.count)",
            ]
        ) {
            let calendar = Calendar.current
            var existingEntriesByDate = PeriodTrackingReconciler.entriesByDay(existingEntries, calendar: calendar)
            var existingRecordStartDates = Set(existingRecords.map { calendar.startOfDay(for: $0.startDate) })

            var createdEntryCount = 0
            var updatedEntryCount = 0
            var createdRecordCount = 0

            for candidate in preview.candidates {
                if let existingEntry = existingEntriesByDate[candidate.date] {
                    merge(candidate: candidate, into: existingEntry)
                    updatedEntryCount += 1
                    continue
                }

                let entry = CycleEntry(date: candidate.date)
                entry.flow = candidate.flow
                entry.symptoms = candidate.symptoms
                entry.mood = candidate.mood
                entry.energyLevel = candidate.energyLevel
                entry.notes = candidate.notes.isEmpty ? nil : candidate.notes.joined(separator: " • ")
                entry.createdAt = Date()
                entry.updatedAt = Date()
                modelContext.insert(entry)
                existingEntriesByDate[candidate.date] = entry
                createdEntryCount += 1
            }

            for candidate in preview.recordCandidates {
                let normalizedStartDate = calendar.startOfDay(for: candidate.startDate)

                guard existingRecordStartDates.contains(normalizedStartDate) == false else {
                    continue
                }

                modelContext.insert(
                    CycleRecord(
                        startDate: normalizedStartDate,
                        endDate: candidate.endDate,
                        calculatedLength: candidate.calculatedLength,
                        periodDuration: candidate.periodDuration,
                        source: "clue_import"
                    )
                )
                existingRecordStartDates.insert(normalizedStartDate)
                createdRecordCount += 1
            }

            _ = PeriodTrackingReconciler().rebuildPredictionGroundTruth(
                settings: settings,
                modelContext: modelContext,
                periodGapLimit: 2
            )

            try? modelContext.save()

            let result = ImportResult(
                importedEntryCount: createdEntryCount + updatedEntryCount,
                createdEntryCount: createdEntryCount,
                updatedEntryCount: updatedEntryCount,
                createdRecordCount: createdRecordCount
            )

            PredictionDebug.event(
                "import.completed",
                metadata: [
                    "source": "clue",
                    "importedEntries": "\(result.importedEntryCount)",
                    "createdEntries": "\(result.createdEntryCount)",
                    "updatedEntries": "\(result.updatedEntryCount)",
                    "createdRecords": "\(result.createdRecordCount)",
                    "earliestDate": preview.earliestDate?.formatted(.dateTime.year().month().day()) ?? "-",
                    "latestDate": preview.latestDate?.formatted(.dateTime.year().month().day()) ?? "-",
                ],
                logger: PredictionLog.prediction,
                level: .info
            )
            PredictionDebug.snapshot(
                source: "ClueDataImporter.importData",
                settings: settings,
                records: currentRecords(from: modelContext) ?? existingRecords
            )

            return result
        }
    }

    private func currentRecords(from modelContext: ModelContext) -> [CycleRecord]? {
        try? modelContext.fetch(
            FetchDescriptor<CycleRecord>(
                sortBy: [SortDescriptor(\.startDate, order: .reverse)]
            )
        )
    }

    private func loadMeasurements(from url: URL) throws -> [ClueMeasurement] {
        let didStartAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if didStartAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        guard let data = try? Data(contentsOf: url) else {
            throw ImportError.inaccessibleFile
        }

        do {
            return try JSONDecoder().decode([ClueMeasurement].self, from: data)
        } catch {
            throw ImportError.invalidJSON
        }
    }

    private func partialImport(for measurement: ClueMeasurement) -> PartialImport {
        switch measurement.type {
        case "period":
            return PartialImport(flow: flow(from: measurement.value.optionValue))
        case "spotting":
            return PartialImport(flow: .spotting)
        case "pain":
            return PartialImport(
                symptoms: measurement.value.optionValues.compactMap(symptom(from:)),
                notes: measurement.value.optionValues.compactMap(painNote(from:))
            )
        case "feelings":
            return PartialImport(mood: measurement.value.optionValues.compactMap(mood(from:)).first)
        case "energy":
            return PartialImport(
                energyLevel: measurement.value.optionValues.compactMap(energyLevel(from:)).max()
            )
        case "pms":
            return PartialImport(notes: measurement.value.optionValues.contains("yes") ? [String(localized: "settings.clueImport.note.pms")] : [])
        case "sleep_duration":
            if let minutes = measurement.value.minutesValue {
                return PartialImport(notes: [sleepNote(minutes: minutes)])
            }
            return PartialImport()
        default:
            return PartialImport()
        }
    }

    private func candidate(from builder: DayBuilder, existingEntry: CycleEntry?) -> EntryCandidate? {
        let addedSymptoms: [Symptom]
        let flowToImport: FlowIntensity?
        let moodToImport: Mood?
        let energyToImport: Int?
        let notesToImport: [String]
        let action: ImportAction

        if let existingEntry {
            let existingSymptoms = Set(existingEntry.symptoms)
            addedSymptoms = builder.symptoms.subtracting(existingSymptoms).sorted { $0.localizedName < $1.localizedName }
            flowToImport = existingEntry.flow == nil ? builder.flow : nil
            moodToImport = existingEntry.mood == nil ? builder.mood : nil
            energyToImport = existingEntry.energyLevel == nil ? builder.energyLevel : nil
            notesToImport = notesToAppend(importedNotes: builder.notes, existingNotes: existingEntry.notes)
            action = .update
        } else {
            addedSymptoms = builder.symptoms.sorted { $0.localizedName < $1.localizedName }
            flowToImport = builder.flow
            moodToImport = builder.mood
            energyToImport = builder.energyLevel
            notesToImport = builder.notes
            action = .create
        }

        guard flowToImport != nil ||
                addedSymptoms.isEmpty == false ||
                moodToImport != nil ||
                energyToImport != nil ||
                notesToImport.isEmpty == false else {
            return nil
        }

        return EntryCandidate(
            date: builder.date,
            action: action,
            flow: flowToImport,
            symptoms: addedSymptoms,
            mood: moodToImport,
            energyLevel: energyToImport,
            notes: notesToImport
        )
    }

    private func makeRecordCandidates(
        from builders: [DayBuilder],
        existingRecords: [CycleRecord]
    ) -> [RecordCandidate] {
        let calendar = Calendar.current
        let periodDates = builders
            .filter { builder in
                guard let flow = builder.flow else {
                    return false
                }
                return flow != .spotting
            }
            .map(\.date)
            .sorted()

        guard periodDates.isEmpty == false else {
            return []
        }

        var runs: [(startDate: Date, endDate: Date)] = []
        var currentStartDate = periodDates[0]
        var currentEndDate = periodDates[0]

        for date in periodDates.dropFirst() {
            let dayGap = calendar.dateComponents([.day], from: currentEndDate, to: date).day ?? 0

            if dayGap <= 2 {
                currentEndDate = date
            } else {
                runs.append((startDate: currentStartDate, endDate: currentEndDate))
                currentStartDate = date
                currentEndDate = date
            }
        }

        runs.append((startDate: currentStartDate, endDate: currentEndDate))

        let existingStartDates = Set(existingRecords.map { calendar.startOfDay(for: $0.startDate) })
        let sortedExistingStartDates = existingRecords.map { calendar.startOfDay(for: $0.startDate) }.sorted()

        var candidates: [RecordCandidate] = []

        for (index, run) in runs.enumerated() {
            let normalizedStartDate = calendar.startOfDay(for: run.startDate)

            guard existingStartDates.contains(normalizedStartDate) == false else {
                continue
            }

            let nextImportedStartDate = runs.indices.contains(index + 1) ? runs[index + 1].startDate : nil
            let nextExistingStartDate = sortedExistingStartDates.first { $0 > normalizedStartDate }
            let nextStartDate = [nextImportedStartDate, nextExistingStartDate].compactMap { $0 }.min()

            let calculatedLength = nextStartDate.flatMap { startDate in
                let dayGap = calendar.dateComponents([.day], from: normalizedStartDate, to: startDate).day ?? 0
                return (21...45).contains(dayGap) ? dayGap : nil
            }

            let periodDuration = (calendar.dateComponents([.day], from: run.startDate, to: run.endDate).day ?? 0) + 1

            candidates.append(
                RecordCandidate(
                    startDate: normalizedStartDate,
                    endDate: run.endDate,
                    periodDuration: periodDuration,
                    calculatedLength: calculatedLength
                )
            )
        }

        return candidates
    }

    private func merge(candidate: EntryCandidate, into entry: CycleEntry) {
        if entry.flow == nil {
            entry.flow = candidate.flow
        }

        if candidate.symptoms.isEmpty == false {
            entry.symptoms = Array(Set(entry.symptoms).union(candidate.symptoms)).sorted { $0.localizedName < $1.localizedName }
        }

        if entry.mood == nil {
            entry.mood = candidate.mood
        }

        if entry.energyLevel == nil {
            entry.energyLevel = candidate.energyLevel
        }

        if candidate.notes.isEmpty == false {
            entry.notes = mergedNotes(existingNotes: entry.notes, importedNotes: candidate.notes)
        }

        entry.updatedAt = Date()
    }

    private func mergedNotes(existingNotes: String?, importedNotes: [String]) -> String? {
        let additions = notesToAppend(importedNotes: importedNotes, existingNotes: existingNotes)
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

    private func notesToAppend(importedNotes: [String], existingNotes: String?) -> [String] {
        importedNotes.filter { note in
            guard let existingNotes else {
                return true
            }
            return existingNotes.localizedCaseInsensitiveContains(note) == false
        }
    }

    private func flow(from option: String?) -> FlowIntensity? {
        switch option {
        case "light":
            .light
        case "medium":
            .medium
        case "heavy":
            .heavy
        case "very_heavy":
            .veryHeavy
        default:
            nil
        }
    }

    private func symptom(from option: String) -> Symptom? {
        switch option {
        case "period_cramps":
            .cramps
        case "lower_back":
            .backPain
        case "headache":
            .headache
        default:
            nil
        }
    }

    private func painNote(from option: String) -> String? {
        switch option {
        case "ovulation":
            String(localized: "settings.clueImport.note.ovulationPain")
        case "vulvar":
            String(localized: "settings.clueImport.note.vulvarPain")
        default:
            nil
        }
    }

    private func mood(from option: String) -> Mood? {
        switch option {
        case "happy":
            .happy
        case "sensitive":
            .sensitive
        case "sad":
            .sad
        case "calm":
            .calm
        case "anxious":
            .anxious
        case "irritable":
            .irritable
        case "energetic":
            .energized
        default:
            nil
        }
    }

    private func energyLevel(from option: String) -> Int? {
        switch option {
        case "exhausted":
            1
        case "tired":
            2
        case "ok":
            3
        case "energetic":
            4
        case "fully_energized":
            5
        default:
            nil
        }
    }

    private func sleepNote(minutes: Int) -> String {
        let hours = minutes / 60
        let remainingMinutes = minutes % 60

        if remainingMinutes == 0 {
            return String(
                format: String(localized: "settings.clueImport.note.sleepHours"),
                locale: .current,
                hours
            )
        }

        return String(
            format: String(localized: "settings.clueImport.note.sleepHoursMinutes"),
            locale: .current,
            hours,
            remainingMinutes
        )
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = Calendar.current.timeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}

private struct ClueMeasurement: Decodable {
    let type: String
    let id: String
    let date: String
    let value: JSONValue
}

private struct PartialImport {
    var flow: FlowIntensity? = nil
    var symptoms: [Symptom] = []
    var mood: Mood? = nil
    var energyLevel: Int? = nil
    var notes: [String] = []

    var isEmpty: Bool {
        flow == nil && symptoms.isEmpty && mood == nil && energyLevel == nil && notes.isEmpty
    }
}

private struct DayBuilder {
    let date: Date
    var flow: FlowIntensity? = nil
    var symptoms: Set<Symptom> = []
    var mood: Mood? = nil
    var energyLevel: Int? = nil
    var notes: [String] = []

    mutating func apply(_ partialImport: PartialImport) {
        if let flow = partialImport.flow {
            self.flow = strongerFlow(current: self.flow, incoming: flow)
        }

        if partialImport.symptoms.isEmpty == false {
            symptoms.formUnion(partialImport.symptoms)
        }

        if mood == nil {
            mood = partialImport.mood
        }

        if let energyLevel = partialImport.energyLevel {
            self.energyLevel = max(self.energyLevel ?? energyLevel, energyLevel)
        }

        for note in partialImport.notes where notes.contains(note) == false {
            notes.append(note)
        }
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

private enum JSONValue: Decodable {
    case object([String: JSONValue])
    case array([JSONValue])
    case string(String)
    case number(Double)
    case bool(Bool)
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()

        if let object = try? container.decode([String: JSONValue].self) {
            self = .object(object)
        } else if let array = try? container.decode([JSONValue].self) {
            self = .array(array)
        } else if let string = try? container.decode(String.self) {
            self = .string(string)
        } else if let number = try? container.decode(Double.self) {
            self = .number(number)
        } else if let bool = try? container.decode(Bool.self) {
            self = .bool(bool)
        } else if container.decodeNil() {
            self = .null
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON value")
        }
    }

    var optionValue: String? {
        switch self {
        case let .object(object):
            if case let .string(value)? = object["option"] {
                return value
            }
            return nil
        default:
            return nil
        }
    }

    var optionValues: [String] {
        switch self {
        case let .array(array):
            return array.compactMap(\.optionValue)
        case .object:
            return optionValue.map { [$0] } ?? []
        default:
            return []
        }
    }

    var minutesValue: Int? {
        switch self {
        case let .object(object):
            if case let .number(value)? = object["minutes"] {
                return Int(value.rounded())
            }
            return nil
        default:
            return nil
        }
    }
}
