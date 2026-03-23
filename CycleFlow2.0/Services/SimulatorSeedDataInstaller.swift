import Foundation
import SwiftData

struct SimulatorSeedRuntime {
    let shouldInstallDemoData: Bool
    let shouldResetBeforeInstall: Bool
    let referenceDate: Date

    nonisolated static var current: Self {
        let environment = ProcessInfo.processInfo.environment
        let installOverride = environment["CYCLEFLOW_SIMULATOR_SEED"].flatMap(Self.parseBoolean)
        let resetOverride = environment["CYCLEFLOW_SIMULATOR_RESET"].flatMap(Self.parseBoolean)

        return Self(
            shouldInstallDemoData: installOverride ?? defaultShouldInstallDemoData,
            shouldResetBeforeInstall: resetOverride ?? false,
            referenceDate: .now
        )
    }

    private nonisolated static var defaultShouldInstallDemoData: Bool {
        #if DEBUG
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
        #else
        return false
        #endif
    }

    private nonisolated static func parseBoolean(_ rawValue: String) -> Bool? {
        switch rawValue.lowercased() {
        case "1", "true", "yes", "on":
            return true
        case "0", "false", "no", "off":
            return false
        default:
            return nil
        }
    }
}

@MainActor
struct SimulatorSeedDataInstaller {
    struct Dataset {
        struct SettingsConfiguration {
            let cycleLength: Int
            let periodDuration: Int
            let lastPeriodStartDate: Date
        }

        let settings: SettingsConfiguration
        let records: [CycleRecord]
        let entries: [CycleEntry]
        let workouts: [WorkoutEntry]
        let metrics: [BodyMetric]
    }

    private let runtime: SimulatorSeedRuntime
    private let calendar: Calendar

    init(
        runtime: SimulatorSeedRuntime = .current,
        calendar: Calendar = .current
    ) {
        self.runtime = runtime
        self.calendar = calendar
    }

    func installIfNeeded(
        settings: CycleSettings,
        records existingRecords: [CycleRecord],
        modelContext: ModelContext
    ) -> Bool {
        guard runtime.shouldInstallDemoData else {
            return false
        }

        let didResetStore = resetStoreIfNeeded(
            keeping: settings,
            modelContext: modelContext
        )

        let entries = fetchEntries(in: modelContext)
        let workouts = fetchWorkouts(in: modelContext)
        let metrics = fetchMetrics(in: modelContext)
        let records = didResetStore ? fetchRecords(in: modelContext) : existingRecords
        let observedRecords = records.filter { $0.isSeed == false }

        guard observedRecords.isEmpty,
              entries.isEmpty,
              workouts.isEmpty,
              metrics.isEmpty else {
            return didResetStore
        }

        let dataset = makeDataset(referenceDate: runtime.referenceDate)
        apply(dataset.settings, to: settings)

        for record in dataset.records {
            modelContext.insert(record)
        }

        for entry in dataset.entries {
            modelContext.insert(entry)
        }

        for workout in dataset.workouts {
            modelContext.insert(workout)
        }

        for metric in dataset.metrics {
            modelContext.insert(metric)
        }

        return true
    }

    private func apply(_ configuration: Dataset.SettingsConfiguration, to settings: CycleSettings) {
        settings.calculationMode = .automatic
        settings.manualCycleLength = configuration.cycleLength
        settings.manualPeriodDuration = configuration.periodDuration
        settings.lastPeriodStartDate = calendar.startOfDay(for: configuration.lastPeriodStartDate)
        settings.todaySectionOrder = TodaySection.defaultOrder
        settings.hiddenTodaySections = []
        settings.healthKitSyncEnabled = false
        settings.notificationsEnabled = false
        settings.onboardingCompleted = true
    }

    private func fetchEntries(in modelContext: ModelContext) -> [CycleEntry] {
        (try? modelContext.fetch(
            FetchDescriptor<CycleEntry>(
                sortBy: [SortDescriptor(\.date, order: .reverse)]
            )
        )) ?? []
    }

    private func fetchWorkouts(in modelContext: ModelContext) -> [WorkoutEntry] {
        (try? modelContext.fetch(
            FetchDescriptor<WorkoutEntry>(
                sortBy: [SortDescriptor(\.date, order: .reverse)]
            )
        )) ?? []
    }

    private func fetchRecords(in modelContext: ModelContext) -> [CycleRecord] {
        (try? modelContext.fetch(
            FetchDescriptor<CycleRecord>(
                sortBy: [SortDescriptor(\.startDate, order: .reverse)]
            )
        )) ?? []
    }

    private func fetchMetrics(in modelContext: ModelContext) -> [BodyMetric] {
        (try? modelContext.fetch(
            FetchDescriptor<BodyMetric>(
                sortBy: [SortDescriptor(\.date, order: .reverse)]
            )
        )) ?? []
    }

    private func resetStoreIfNeeded(
        keeping activeSettings: CycleSettings,
        modelContext: ModelContext
    ) -> Bool {
        guard runtime.shouldResetBeforeInstall else {
            return false
        }

        var didChange = false

        for record in fetchRecords(in: modelContext) {
            modelContext.delete(record)
            didChange = true
        }

        for entry in fetchEntries(in: modelContext) {
            modelContext.delete(entry)
            didChange = true
        }

        for workout in fetchWorkouts(in: modelContext) {
            modelContext.delete(workout)
            didChange = true
        }

        for metric in fetchMetrics(in: modelContext) {
            modelContext.delete(metric)
            didChange = true
        }

        let settingsDescriptor = FetchDescriptor<CycleSettings>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        let allSettings = (try? modelContext.fetch(settingsDescriptor)) ?? []

        for settings in allSettings where settings.id != activeSettings.id {
            modelContext.delete(settings)
            didChange = true
        }

        return didChange
    }

    private func makeDataset(referenceDate: Date) -> Dataset {
        let referenceDay = calendar.startOfDay(for: referenceDate)
        let cycleLength = 29
        let periodDuration = 5
        let currentCycleStart = date(relativeTo: referenceDay, dayOffset: -11, hour: 9)
        let previousCycleStart = date(relativeTo: referenceDay, dayOffset: -40, hour: 9)
        let secondPreviousCycleStart = date(relativeTo: referenceDay, dayOffset: -68, hour: 9)
        let thirdPreviousCycleStart = date(relativeTo: referenceDay, dayOffset: -97, hour: 9)
        let fourthPreviousCycleStart = date(relativeTo: referenceDay, dayOffset: -127, hour: 9)

        let records = [
            cycleRecord(
                startDate: fourthPreviousCycleStart,
                periodDuration: periodDuration,
                calculatedLength: 30
            ),
            cycleRecord(
                startDate: thirdPreviousCycleStart,
                periodDuration: periodDuration,
                calculatedLength: 29
            ),
            cycleRecord(
                startDate: secondPreviousCycleStart,
                periodDuration: periodDuration,
                calculatedLength: 28
            ),
            cycleRecord(
                startDate: previousCycleStart,
                periodDuration: periodDuration,
                calculatedLength: 29
            ),
            cycleRecord(
                startDate: currentCycleStart,
                periodDuration: periodDuration,
                calculatedLength: nil
            ),
        ]

        let entries = [
            cycleEntry(
                date: date(relativeTo: referenceDay, dayOffset: -11, hour: 8),
                flow: .heavy,
                symptoms: [.cramps, .fatigue],
                mood: .sensitive,
                energyLevel: 2,
                notes: "Erster Tag. Lockerer Spaziergang statt Training."
            ),
            cycleEntry(
                date: date(relativeTo: referenceDay, dayOffset: -10, hour: 8),
                flow: .medium,
                symptoms: [.cramps, .backPain],
                mood: .calm,
                energyLevel: 2,
                notes: "Weniger Druck, aber noch etwas Ziehen im unteren Ruecken."
            ),
            cycleEntry(
                date: date(relativeTo: referenceDay, dayOffset: -9, hour: 8),
                flow: .medium,
                symptoms: [.fatigue],
                mood: .happy,
                energyLevel: 3,
                notes: "Energie kommt langsam zurueck."
            ),
            cycleEntry(
                date: date(relativeTo: referenceDay, dayOffset: -8, hour: 8),
                flow: .light,
                symptoms: [.bloating],
                mood: .energized,
                energyLevel: 4,
                notes: "Leichter Tag. Spaeter wieder Krafttraining moeglich."
            ),
            cycleEntry(
                date: date(relativeTo: referenceDay, dayOffset: -7, hour: 8),
                flow: .light,
                symptoms: [],
                mood: .happy,
                energyLevel: 4,
                notes: "Periode klingt ab."
            ),
        ]

        let workouts = [
            workout(
                date: date(relativeTo: referenceDay, dayOffset: -37, hour: 18),
                type: .mobility,
                durationMinutes: 20,
                cycleDay: 4,
                phase: .menstruation,
                rpe: 3,
                feel: .normal,
                notes: "Sanfte Mobilitaet und Atemarbeit."
            ),
            workout(
                date: date(relativeTo: referenceDay, dayOffset: -33, hour: 18),
                type: .strength,
                durationMinutes: 48,
                cycleDay: 8,
                phase: .follicular,
                rpe: 6,
                feel: .strong,
                notes: "Kniebeugen und Rudern fuehlten sich leicht an."
            ),
            workout(
                date: date(relativeTo: referenceDay, dayOffset: -30, hour: 18),
                type: .strength,
                durationMinutes: 55,
                cycleDay: 11,
                phase: .follicular,
                rpe: 7,
                feel: .strong,
                isPR: true,
                prValue: 92.5,
                prUnit: "kg",
                notes: "Neue Bestleistung bei der Kniebeuge."
            ),
            workout(
                date: date(relativeTo: referenceDay, dayOffset: -27, hour: 17),
                type: .cardio,
                durationMinutes: 38,
                cycleDay: 14,
                phase: .follicular,
                rpe: 6,
                feel: .strong,
                notes: "Intervalllauf mit gutem Push."
            ),
            workout(
                date: date(relativeTo: referenceDay, dayOffset: -26, hour: 17),
                type: .hiit,
                durationMinutes: 32,
                cycleDay: 15,
                phase: .follicular,
                rpe: 7,
                feel: .strong,
                isPR: true,
                prValue: 420,
                prUnit: "kcal",
                notes: "Kurzes, explosives Intervallfenster vor dem Eisprung."
            ),
            workout(
                date: date(relativeTo: referenceDay, dayOffset: -24, hour: 17),
                type: .cycling,
                durationMinutes: 52,
                cycleDay: 17,
                phase: .ovulation,
                rpe: 7,
                feel: .normal,
                isPR: true,
                prValue: 28.2,
                prUnit: "km",
                notes: "Schnellste Runde des Monats."
            ),
            workout(
                date: date(relativeTo: referenceDay, dayOffset: -21, hour: 18),
                type: .strength,
                durationMinutes: 44,
                cycleDay: 20,
                phase: .luteal,
                rpe: 8,
                feel: .normal,
                notes: "Gewicht okay, aber deutlich anstrengender."
            ),
            workout(
                date: date(relativeTo: referenceDay, dayOffset: -18, hour: 18),
                type: .cardio,
                durationMinutes: 34,
                cycleDay: 23,
                phase: .luteal,
                rpe: 8,
                feel: .weak,
                notes: "Puls fuehlte sich schneller hoch an."
            ),
            workout(
                date: date(relativeTo: referenceDay, dayOffset: -15, hour: 18),
                type: .mobility,
                durationMinutes: 28,
                cycleDay: 26,
                phase: .luteal,
                rpe: 9,
                feel: .weak,
                notes: "Bewusst Deload statt harter Session."
            ),
            workout(
                date: date(relativeTo: referenceDay, dayOffset: -5, hour: 18),
                type: .strength,
                durationMinutes: 50,
                cycleDay: 7,
                phase: .follicular,
                rpe: 6,
                feel: .strong,
                notes: "Saubere Technik und stabile Wiederholungen."
            ),
            workout(
                date: date(relativeTo: referenceDay, dayOffset: -2, hour: 18),
                type: .cycling,
                durationMinutes: 42,
                cycleDay: 10,
                phase: .follicular,
                rpe: 7,
                feel: .strong,
                notes: "Tempo fuehlte sich kontrolliert an."
            ),
            workout(
                date: date(relativeTo: referenceDay, dayOffset: -1, hour: 18),
                type: .strength,
                durationMinutes: 46,
                cycleDay: 11,
                phase: .follicular,
                rpe: 7,
                feel: .strong,
                isPR: true,
                prValue: 95,
                prUnit: "kg",
                notes: "Noch ein PR im Power Window."
            ),
        ]

        let metrics = [
            bodyMetric(
                date: date(relativeTo: referenceDay, dayOffset: -21, hour: 7),
                weight: 64.0,
                isBloated: true,
                source: .appleHealth,
                phase: .luteal,
                cycleDay: 20,
                healthKitUUID: "seed-health-weight-1",
                notes: "PMS, etwas gespannt."
            ),
            bodyMetric(
                date: date(relativeTo: referenceDay, dayOffset: -17, hour: 7),
                weight: 64.3,
                isBloated: true,
                source: .appleHealth,
                phase: .luteal,
                cycleDay: 24,
                healthKitUUID: "seed-health-weight-2",
                notes: "Abends mehr Wasser und Voelegefuehl."
            ),
            bodyMetric(
                date: date(relativeTo: referenceDay, dayOffset: -15, hour: 7),
                weight: 64.1,
                isBloated: true,
                source: .appleHealth,
                phase: .luteal,
                cycleDay: 26,
                healthKitUUID: "seed-health-weight-3",
                notes: "Typische Schwankung kurz vor der Periode."
            ),
            bodyMetric(
                date: date(relativeTo: referenceDay, dayOffset: -9, hour: 20),
                weight: 64.4,
                isBloated: true,
                source: .manual,
                phase: .menstruation,
                cycleDay: 3,
                notes: "Manueller Vergleichswert direkt zu Beginn der Periode."
            ),
            bodyMetric(
                date: date(relativeTo: referenceDay, dayOffset: -8, hour: 20),
                weight: 64.6,
                isBloated: true,
                source: .appleHealth,
                phase: .menstruation,
                cycleDay: 4,
                healthKitUUID: "seed-health-weight-4",
                notes: "Apple-Health-Import waehrend der Periode."
            ),
        ]

        return Dataset(
            settings: Dataset.SettingsConfiguration(
                cycleLength: cycleLength,
                periodDuration: periodDuration,
                lastPeriodStartDate: currentCycleStart
            ),
            records: records,
            entries: entries,
            workouts: workouts,
            metrics: metrics
        )
    }

    private func cycleRecord(
        startDate: Date,
        periodDuration: Int,
        calculatedLength: Int?
    ) -> CycleRecord {
        let record = CycleRecord(
            startDate: startDate,
            endDate: calendar.date(byAdding: .day, value: periodDuration - 1, to: startDate),
            periodDuration: periodDuration,
            source: "manual"
        )
        record.calculatedLength = calculatedLength
        return record
    }

    private func cycleEntry(
        date: Date,
        flow: FlowIntensity,
        symptoms: [Symptom],
        mood: Mood,
        energyLevel: Int,
        notes: String
    ) -> CycleEntry {
        let entry = CycleEntry(
            date: date,
            energyLevel: energyLevel,
            notes: notes
        )
        entry.flow = flow
        entry.symptoms = symptoms
        entry.mood = mood
        return entry
    }

    private func workout(
        date: Date,
        type: WorkoutType,
        durationMinutes: Int,
        cycleDay: Int,
        phase: CyclePhase,
        rpe: Int,
        feel: WorkoutFeel,
        isPR: Bool = false,
        prValue: Double? = nil,
        prUnit: String? = nil,
        notes: String
    ) -> WorkoutEntry {
        WorkoutEntry(
            date: date,
            workoutType: type.rawValue,
            durationSeconds: Double(durationMinutes * 60),
            cycleDay: cycleDay,
            phaseRaw: phase.rawValue,
            rpe: rpe,
            isPR: isPR,
            prValue: prValue,
            prUnit: prUnit,
            notes: notes,
            feelRaw: feel.rawValue
        )
    }

    private func bodyMetric(
        date: Date,
        weight: Double,
        isBloated: Bool,
        source: BodyMetricSource,
        phase: CyclePhase,
        cycleDay: Int,
        healthKitUUID: String? = nil,
        notes: String
    ) -> BodyMetric {
        BodyMetric(
            date: date,
            weight: weight,
            isBloated: isBloated,
            notes: notes,
            healthKitUUID: healthKitUUID,
            sourceRaw: source.rawValue,
            phaseRaw: phase.rawValue,
            cycleDay: cycleDay
        )
    }

    private func date(relativeTo referenceDay: Date, dayOffset: Int, hour: Int) -> Date {
        let day = calendar.date(byAdding: .day, value: dayOffset, to: referenceDay) ?? referenceDay
        return calendar.date(
            bySettingHour: hour,
            minute: 0,
            second: 0,
            of: day
        ) ?? day
    }
}
