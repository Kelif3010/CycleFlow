import Foundation
import SwiftData
import Testing
@testable import CycleFlow

@Suite("DataExportService")
@MainActor
struct DataExportServiceTests {
    private let service = DataExportService()

    @MainActor
    @Test("returns header-only CSV when no user data exists")
    func returnsHeaderOnlyCSVForEmptyStore() throws {
        let store = try ExportTestStore()
        let settings = makeSettings(lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 1))

        let csv = try service.makeCSV(
            modelContext: store.context,
            settings: settings
        )

        #expect(
            csv == "Datum,Phase,Zyklustag,Flow,Symptome,Stimmung,Energie,Workout-Typ,Dauer,RPE,Feel,PR,Gewicht,Bloating,Notizen"
        )
    }

    @MainActor
    @Test("escapes notes safely and includes rows from all tracked entity types")
    func escapesSpecialCharactersAndIncludesAllTrackedEntities() throws {
        let store = try ExportTestStore()
        let settings = makeSettings(lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 1))

        let record = CycleRecord(
            startDate: makeDate(year: 2026, month: 3, day: 1),
            endDate: makeDate(year: 2026, month: 3, day: 5),
            calculatedLength: 28,
            periodDuration: 5,
            source: "import"
        )
        let entry = CycleEntry(
            date: makeDate(year: 2026, month: 3, day: 2),
            flowRaw: FlowIntensity.medium.rawValue,
            symptomsRaw: [Symptom.cramps.rawValue],
            moodRaw: Mood.calm.rawValue,
            energyLevel: 4,
            notes: "Line 1, \"quoted\"\nLine 2"
        )
        let workout = WorkoutEntry(
            date: makeDate(year: 2026, month: 3, day: 3),
            workoutType: WorkoutType.strength.rawValue,
            durationSeconds: 2700,
            cycleDay: 3,
            phaseRaw: CyclePhase.menstruation.rawValue,
            rpe: 8,
            isPR: true,
            prValue: 110,
            prUnit: "kg",
            notes: "Session note",
            feelRaw: WorkoutFeel.strong.rawValue
        )
        let metric = BodyMetric(
            date: makeDate(year: 2026, month: 3, day: 4),
            weight: 65.4,
            isBloated: true,
            notes: "Weight note",
            phaseRaw: CyclePhase.follicular.rawValue,
            cycleDay: 4
        )

        store.context.insert(record)
        store.context.insert(entry)
        store.context.insert(workout)
        store.context.insert(metric)

        let csv = try service.makeCSV(
            modelContext: store.context,
            settings: settings
        )

        #expect(csv.contains("Zyklusdatensatz: Ende=2026-03-05; Zykluslaenge=28; Periodendauer=5; Quelle=import"))
        #expect(csv.contains("\"Line 1, \"\"quoted\"\"\nLine 2\""))
        #expect(csv.contains("110 kg"))
        #expect(csv.contains("65.4"))
        #expect(csv.contains("Weight note"))
    }

    @MainActor
    @Test("writes export into a flat temp csv file")
    func writesExportIntoFlatTempCSVFile() throws {
        let store = try ExportTestStore()
        let settings = makeSettings(lastPeriodStartDate: makeDate(year: 2026, month: 3, day: 1))

        let url = try service.exportFileURL(
            modelContext: store.context,
            settings: settings
        )

        #expect(url.pathExtension == "csv")
        #expect(url.lastPathComponent.contains("/") == false)
        #expect(FileManager.default.fileExists(atPath: url.path))

        try? FileManager.default.removeItem(at: url)
    }

    private func makeSettings(lastPeriodStartDate: Date) -> CycleSettings {
        let settings = CycleSettings(
            manualCycleLength: 28,
            manualPeriodDuration: 5,
            lastPeriodStartDate: lastPeriodStartDate
        )
        settings.calculationMode = .manual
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

@MainActor
private struct ExportTestStore {
    let container: ModelContainer
    let context: ModelContext

    init() throws {
        let schema = Schema([
            CycleEntry.self,
            CycleRecord.self,
            WorkoutEntry.self,
            BodyMetric.self,
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        container = try ModelContainer(for: schema, configurations: [configuration])
        context = ModelContext(container)
    }
}
