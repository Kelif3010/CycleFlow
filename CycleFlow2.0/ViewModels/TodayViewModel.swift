import Foundation
import Observation
import SwiftData
import WidgetKit

@MainActor
@Observable
final class TodayViewModel {
    private enum SaveError: LocalizedError {
        case entryUpdateFailed
        case persistenceFailed

        var errorDescription: String? {
            switch self {
            case .entryUpdateFailed:
                return String(
                    localized: "period.log.save.entry.failed",
                    defaultValue: "Der Zykluseintrag konnte nicht vorbereitet werden. Bitte versuche es erneut."
                )
            case .persistenceFailed:
                return String(
                    localized: "period.log.save.failed",
                    defaultValue: "Der Zykluseintrag konnte nicht gespeichert werden. Bitte versuche es erneut."
                )
            }
        }
    }

    struct DailyDecision {
        struct Signal: Identifiable, Hashable {
            let icon: String
            let text: String

            var id: String { "\(icon)-\(text)" }
        }

        enum Kind {
            case push
            case moderate
            case recovery

            var localizedTitle: String {
                switch self {
                case .push:
                    return String(localized: "today.decision.kind.push", defaultValue: "Push")
                case .moderate:
                    return String(localized: "today.decision.kind.moderate", defaultValue: "Moderat")
                case .recovery:
                    return String(localized: "today.decision.kind.recovery", defaultValue: "Recovery")
                }
            }

            var headline: String {
                switch self {
                case .push:
                    return String(localized: "today.decision.headline.push", defaultValue: "Heute kannst du pushen.")
                case .moderate:
                    return String(localized: "today.decision.headline.moderate", defaultValue: "Heute ist eher ein moderater Trainingstag.")
                case .recovery:
                    return String(localized: "today.decision.headline.recovery", defaultValue: "Heute ist eher Recovery sinnvoll.")
                }
            }

            var heroSummary: String {
                switch self {
                case .push:
                    return String(localized: "today.decision.hero.push", defaultValue: "Heute spricht mehr für Intensität als für Zurückhaltung.")
                case .moderate:
                    return String(localized: "today.decision.hero.moderate", defaultValue: "Kontrolliertes Volumen passt heute besser als Maximum.")
                case .recovery:
                    return String(localized: "today.decision.hero.recovery", defaultValue: "Etwas Entlastung ist heute meist sinnvoller als Spitzenlast.")
                }
            }

            var coachTip: String {
                switch self {
                case .push:
                    return String(localized: "today.decision.coach.push", defaultValue: "Plane die Hauptübung für deine schwersten, technisch sauberen Sätze und halte den Fokus im ersten Hauptblock hoch.")
                case .moderate:
                    return String(localized: "today.decision.coach.moderate", defaultValue: "Nutze ein planbares Arbeitsgewicht und beende die Session mit ein bis zwei Wiederholungen im Tank.")
                case .recovery:
                    return String(localized: "today.decision.coach.recovery", defaultValue: "Wenn du trainierst, halte es bei Mobilität, lockeren Cardio-Minuten oder Techniksätzen ohne Druck.")
                }
            }

            var primaryActionHint: String {
                switch self {
                case .push:
                    return String(localized: "today.decision.cta.push", defaultValue: "Schwere Sätze oder ein PR-Versuch")
                case .moderate:
                    return String(localized: "today.decision.cta.moderate", defaultValue: "Kontrolliertes Volumen statt Maximum")
                case .recovery:
                    return String(localized: "today.decision.cta.recovery", defaultValue: "Mobilitaet, Spaziergang oder Deload")
                }
            }

            /// Goal- and phase-specific workout suggestion (16 combinations: 4 goals × 4 phases).
            /// No absolute weight numbers — applicable for all fitness levels.
            func workoutSuggestion(for phase: CyclePhase, goal: TrainingGoal) -> String {
                switch (phase, goal) {
                case (.ovulation, .strength):
                    return "Compound-Schwerpunkt: Kniebeugen, Kreuzheben oder Bankdrücken — die beste Phase für schwere Sätze."
                case (.follicular, .strength):
                    return "Grundübungen mit Progressionsfokus: 4–5 Sätze, 4–6 Wdh. Volumen schrittweise aufbauen."
                case (.luteal, .strength):
                    return "Technisch saubere Sätze ohne PR-Zwang — Qualität über Quantität, ein bis zwei Wdh. im Tank lassen."
                case (.menstruation, .strength):
                    return "Wenn die Energie passt: 2–3 moderate Kraftsätze. Kein Druck auf Gewicht oder Volumen."
                case (.ovulation, .endurance):
                    return "Intervall- oder Tempo-Einheit — deine Ausdauerkapazität ist jetzt auf dem Höhepunkt."
                case (.follicular, .endurance):
                    return "Progressiver Dauerlauf oder Radeinheit — Länge und Tempo schrittweise steigern."
                case (.luteal, .endurance):
                    return "Lockerer Dauerlauf oder Zone-2-Einheit — Intensität zurücknehmen, Umfang halten."
                case (.menstruation, .endurance):
                    return "Spazieren, Schwimmen oder lockeres Radfahren — kein Druck auf Pace oder Distanz."
                case (.ovulation, .generalFitness):
                    return "Ganzkörper-Circuit oder HIIT — Energie und Koordination jetzt vollständig nutzen."
                case (.follicular, .generalFitness):
                    return "Funktionelles Training oder Ganzkörper-Session — Aufbau und Vielfalt kombinieren."
                case (.luteal, .generalFitness):
                    return "Yoga, Pilates oder moderates Ganzkörpertraining — Qualität und Gleichgewicht im Fokus."
                case (.menstruation, .generalFitness):
                    return "Sanfte Bewegung: Yoga, Spazieren oder Stretching — das, was sich gut anfühlt."
                case (.ovulation, .reentry):
                    return "Leichte Einheit mit Fokus auf Technik und Freude — in deinem Tempo, ohne Erwartungsdruck."
                case (.follicular, .reentry):
                    return "Kurze Ganzkörper-Session: 2–3 Übungen, 2–3 Sätze — einfach und machbar."
                case (.luteal, .reentry):
                    return "Spazieren, Stretching oder sanfte Mobilität — achte auf deinen Körper."
                case (.menstruation, .reentry):
                    return "Pause oder minimale Bewegung — vollständige Erholung ist heute der richtige Schritt."
                }
            }
        }

        let kind: Kind
        let headline: String
        let explanation: String
        let supportingSignals: [Signal]
        let isPersonalized: Bool
        let isAdjustedByCheckin: Bool
        let cyclesCount: Int
        let trainingGoal: TrainingGoal

        var sourceLabel: String {
            if isAdjustedByCheckin {
                return String(localized: "today.decision.source.checkin", defaultValue: "Basierend auf deinem heutigen Gefühl")
            }
            if isPersonalized {
                return String(localized: "today.decision.source.personalized", defaultValue: "Persönlicher Verlauf")
            }
            return String(localized: "today.decision.source.phaseFallback", defaultValue: "Phasenbasiert")
        }
    }

    struct NutritionRecommendation {
        let tip: NutritionTip
        let context: String?

        var isPersonalized: Bool {
            context != nil
        }

        static func fallback(for phase: CyclePhase) -> Self {
            Self(tip: phase.todayNutritionTip, context: nil)
        }
    }

    private struct NutritionSignalCounts {
        var symptomCycles: [Symptom: Int] = [:]
        var moodSwingCycles: Int = 0
    }

    private let calculator = CycleCalculator()
    private let periodTrackingReconciler = PeriodTrackingReconciler()
    private let bodyMetricAnalyzer = BodyMetricAnalyzer()
    private var lastExternalSyncSignature: String?
    private var activeCheckinScore: Int = 0

    var currentPhase: CyclePhase = .follicular
    var cycleDay: Int = 1
    var cycleLength: Int = 29
    var periodDuration: Int = 5
    var daysUntilPeriod: Int = 0
    var daysUntilOvulation: Int = 0
    var confidenceLevel: ConfidenceLevel = .low
    var recentEntries: [CycleEntry] = []
    var currentSettings: CycleSettings?
    var weightSummary: BodyMetricAnalyzer.Summary?
    var dailyDecision: DailyDecision?
    var nutritionRecommendation: NutritionRecommendation = .fallback(for: .follicular)
    var shouldShowCheckin: Bool = true
    private var recoverySnapshot: HealthKitManager.RecoverySnapshot?

    var isInPowerWindow: Bool {
        calculator.isPowerWindow(cycleDay: cycleDay, cycleLength: cycleLength)
    }

    var heroSummaryText: String {
        if isInPowerWindow {
            return String(
                localized: "today.hero.powerWindow.summary",
                defaultValue: "Deine stärksten Tage. Dein Körper läuft gerade auf Hochtouren."
            )
        }
        return dailyDecision?.kind.heroSummary ?? currentPhase.heroSummary
    }

    var heroGymTipText: String {
        dailyDecision?.kind.coachTip ?? currentPhase.gymTip
    }

    func update(
        settings: CycleSettings,
        records: [CycleRecord],
        entries: [CycleEntry],
        workouts: [WorkoutEntry] = [],
        metrics: [BodyMetric] = []
    ) {
        PredictionDebug.measure(
            "TodayViewModel.update",
            metadata: [
                "records": "\(records.count)",
                "entries": "\(entries.count)",
                "workouts": "\(workouts.count)",
                "metrics": "\(metrics.count)",
            ]
        ) {
            let referenceDate = Calendar.current.startOfDay(for: .now)
            let forecastDay = calculator.forecast(
                settings: settings,
                records: records,
                startDate: referenceDate,
                days: 1
            ).first

            currentSettings = settings
            cycleLength = forecastDay?.predictedCycleLength
                ?? calculator.effectiveCycleLength(settings: settings, records: records)
            periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
            cycleDay = forecastDay?.cycleDay
                ?? calculator.cycleDay(
                    from: settings.lastPeriodStartDate,
                    cycleLength: cycleLength,
                    referenceDate: referenceDate
                )
            currentPhase = forecastDay?.phase
                ?? calculator.phase(
                    cycleDay: cycleDay,
                    periodDuration: periodDuration,
                    cycleLength: cycleLength
                )
            daysUntilPeriod = calculator.daysUntilNextPeriod(
                settings: settings,
                records: records,
                referenceDate: referenceDate
            )
            daysUntilOvulation = calculator.daysUntilOvulation(
                settings: settings,
                records: records,
                referenceDate: referenceDate
            )
            let nextPeriodWindow = calculator.nextPeriodWindow(
                settings: settings,
                records: records,
                referenceDate: referenceDate
            )
            let nextOvulationWindow = calculator.nextOvulationWindow(
                settings: settings,
                records: records,
                referenceDate: referenceDate
            )
            confidenceLevel = nextPeriodWindow?.confidence ?? calculator.confidence(from: records)
            recentEntries = Array(entries.prefix(3))
            nutritionRecommendation = makeNutritionRecommendation(
                phase: currentPhase,
                entries: entries,
                records: records,
                referenceDate: referenceDate
            )
            weightSummary = bodyMetricAnalyzer.summary(from: metrics)
            activeCheckinScore = MorningCheckinViewModel.todaysData()?.decisionScore ?? 0
            shouldShowCheckin = MorningCheckinViewModel.shouldShowCheckin()
            dailyDecision = makeDailyDecision(
                workouts: workouts,
                weightSummary: weightSummary,
                recordsCount: records.filter { $0.source != "seed" }.count,
                snapshot: recoverySnapshot
            )

            PredictionDebug.snapshot(
                source: "TodayViewModel.update",
                settings: settings,
                records: records,
                referenceDate: referenceDate
            )

            let trainingFocus = dailyDecision?.kind.localizedTitle ?? currentPhase.localizedName
            syncExternalLayersIfNeeded(
                settings: settings,
                records: records,
                phase: currentPhase,
                cycleDay: cycleDay,
                trainingFocus: trainingFocus,
                nextPeriodWindow: nextPeriodWindow,
                nextOvulationWindow: nextOvulationWindow
            )
        }
    }

    /// Apply a HealthKit recovery snapshot after the initial synchronous update.
    /// Called asynchronously from TodayScreen after `update()` completes.
    func applyRecoverySnapshot(
        _ snapshot: HealthKitManager.RecoverySnapshot?,
        workouts: [WorkoutEntry],
        metrics: [BodyMetric],
        records: [CycleRecord]
    ) {
        recoverySnapshot = snapshot
        weightSummary = bodyMetricAnalyzer.summary(from: metrics)
        dailyDecision = makeDailyDecision(
            workouts: workouts,
            weightSummary: weightSummary,
            recordsCount: records.filter { $0.source != "seed" }.count,
            snapshot: snapshot
        )
    }

    /// Reload today's check-in data and rebuild the daily decision.
    /// Called from TodayScreen after the user completes or skips the check-in.
    func applyCheckin(workouts: [WorkoutEntry], metrics: [BodyMetric], records: [CycleRecord]) {
        activeCheckinScore = MorningCheckinViewModel.todaysData()?.decisionScore ?? 0
        shouldShowCheckin = MorningCheckinViewModel.shouldShowCheckin()
        weightSummary = bodyMetricAnalyzer.summary(from: metrics)
        dailyDecision = makeDailyDecision(
            workouts: workouts,
            weightSummary: weightSummary,
            recordsCount: records.filter { $0.source != "seed" }.count,
            snapshot: recoverySnapshot
        )
    }

    private func makeNutritionRecommendation(
        phase: CyclePhase,
        entries: [CycleEntry],
        records: [CycleRecord],
        referenceDate: Date
    ) -> NutritionRecommendation {
        let counts = nutritionSignalCounts(
            entries: entries,
            records: records,
            referenceDate: referenceDate
        )
        let minimumMatchingCycles = 2

        let candidates: [(index: Int, tip: NutritionTip, matchCount: Int, context: String?)] =
            phase.nutritionTips.enumerated().compactMap { index, tip -> (index: Int, tip: NutritionTip, matchCount: Int, context: String?)? in
            let matchCount = nutritionMatchCount(for: tip, counts: counts)
            guard matchCount >= minimumMatchingCycles else {
                return nil
            }

            return (
                index: index,
                tip: tip,
                matchCount: matchCount,
                context: nutritionContext(for: tip)
            )
        }

        guard let bestMatch = candidates.max(by: { lhs, rhs in
            if lhs.matchCount == rhs.matchCount {
                return lhs.index > rhs.index
            }
            return lhs.matchCount < rhs.matchCount
        }) else {
            return .fallback(for: phase)
        }

        return NutritionRecommendation(
            tip: bestMatch.tip,
            context: bestMatch.context
        )
    }

    private func nutritionSignalCounts(
        entries: [CycleEntry],
        records: [CycleRecord],
        referenceDate: Date
    ) -> NutritionSignalCounts {
        let realRecords = records
            .filter { !$0.isSeed }
            .sorted { $0.startDate < $1.startDate }
        guard realRecords.count >= 3 else {
            return NutritionSignalCounts()
        }

        let calendar = Calendar.current
        let recentRecords = Array(realRecords.suffix(3))
        let firstRecentIndex = realRecords.count - recentRecords.count
        let moodSwingMoods: Set<Mood> = [.sensitive, .irritable, .anxious, .sad]
        var counts = NutritionSignalCounts()

        for offset in recentRecords.indices {
            let absoluteIndex = firstRecentIndex + offset
            let start = calendar.startOfDay(for: realRecords[absoluteIndex].startDate)
            let end: Date
            if absoluteIndex + 1 < realRecords.count {
                end = calendar.startOfDay(for: realRecords[absoluteIndex + 1].startDate)
            } else {
                end = calendar.date(
                    byAdding: .day,
                    value: 1,
                    to: calendar.startOfDay(for: referenceDate)
                ) ?? referenceDate
            }

            let cycleEntries = entries.filter { entry in
                let entryDay = calendar.startOfDay(for: entry.date)
                return start <= entryDay && entryDay < end
            }

            let cycleSymptoms = Set(cycleEntries.flatMap(\.symptoms))
            for symptom in cycleSymptoms {
                counts.symptomCycles[symptom, default: 0] += 1
            }

            let hasMoodSwingSignal = cycleEntries.contains { entry in
                guard let mood = entry.mood else {
                    return false
                }
                return moodSwingMoods.contains(mood)
            }

            if hasMoodSwingSignal {
                counts.moodSwingCycles += 1
            }
        }

        return counts
    }

    private func nutritionMatchCount(
        for tip: NutritionTip,
        counts: NutritionSignalCounts
    ) -> Int {
        if let symptom = tip.relatedSymptom {
            return counts.symptomCycles[symptom, default: 0]
        }

        if tip.id == "lut_b6" {
            return counts.moodSwingCycles
        }

        return 0
    }

    private func nutritionContext(for tip: NutritionTip) -> String? {
        switch tip.id {
        case "men_iron":
            return String(
                localized: "nutrition.card.personalized.context.fatigue",
                defaultValue: "Weil du in den letzten 3 Zyklen öfter Erschöpfung loggst, steht Eisen heute eher im Fokus."
            )
        case "men_magnesium":
            return String(
                localized: "nutrition.card.personalized.context.cramps",
                defaultValue: "Weil du in den letzten 3 Zyklen öfter Krämpfe loggst, passt Magnesium heute besonders gut."
            )
        case "men_hydration":
            return String(
                localized: "nutrition.card.personalized.context.headache",
                defaultValue: "Weil du in den letzten 3 Zyklen öfter Kopfschmerzen loggst, ist Hydrierung heute besonders sinnvoll."
            )
        case "lut_b6":
            // Stimmungsschwankungen liegen im Modell als Mood-Signale vor, nicht als Symptom.
            return String(
                localized: "nutrition.card.personalized.context.mood_swings",
                defaultValue: "Weil du in den letzten 3 Zyklen öfter reizbar, sensibel oder angespannt warst, kann Vitamin B6 heute gut passen."
            )
        case "lut_potassium":
            return String(
                localized: "nutrition.card.personalized.context.bloating",
                defaultValue: "Weil du in den letzten 3 Zyklen öfter Wassereinlagerungen loggst, kann kaliumreiche Kost heute ein guter Fokus sein."
            )
        default:
            return nil
        }
    }

    func makeDraft(
        from entries: [CycleEntry] = [],
        referenceDate: Date = .now
    ) -> PeriodLogDraft {
        let normalizedReferenceDate = Calendar.current.startOfDay(for: referenceDate)
        let entriesByDay = PeriodTrackingReconciler.entriesByDay(entries)

        if let existingEntry = entriesByDay[normalizedReferenceDate] {
            return PeriodLogDraft(
                date: referenceDate,
                flow: existingEntry.flow,
                symptoms: Set(existingEntry.symptoms),
                mood: existingEntry.mood,
                energyLevel: existingEntry.energyLevel ?? 3,
                notes: existingEntry.notes ?? ""
            )
        }

        // Use the most recent logged flow as default — feels familiar, not random
        let lastFlow = entries
            .sorted { $0.date > $1.date }
            .first(where: { $0.flow != nil })?.flow

        return PeriodLogDraft(
            date: referenceDate,
            flow: lastFlow ?? .medium,
            symptoms: [],
            mood: nil,
            energyLevel: 3,
            notes: ""
        )
    }

    func save(
        draft: PeriodLogDraft,
        modelContext: ModelContext,
        settings: CycleSettings,
        records: [CycleRecord],
        healthKitManager: HealthKitManager
    ) async throws {
        let entry: CycleEntry

        do {
            entry = try periodTrackingReconciler.upsertEntry(
                on: draft.date,
                modelContext: modelContext
            ) { entry in
                entry.flow = draft.flow
                entry.symptoms = Array(draft.symptoms).sorted { $0.localizedName < $1.localizedName }
                entry.mood = draft.mood
                entry.energyLevel = draft.energyLevel
                entry.notes = draft.notes.isEmpty ? nil : draft.notes
            }
        } catch {
            PredictionDebug.event(
                "period.save.failed",
                metadata: [:],
                logger: PredictionLog.prediction,
                level: .error
            )
            throw SaveError.entryUpdateFailed
        }

        let previousAnchor = Calendar.current.startOfDay(for: settings.lastPeriodStartDate)
        let normalizedEntryDate = Calendar.current.startOfDay(for: entry.date)
        let wasHistoricalCorrection = normalizedEntryDate < previousAnchor

        PredictionDebug.event(
            "period.added",
            metadata: [
                "date": normalizedEntryDate.formatted(.dateTime.year().month().day()),
                "flow": entry.flow?.rawValue ?? "-",
                "previousAnchor": previousAnchor.formatted(.dateTime.year().month().day()),
                "historicalCorrection": wasHistoricalCorrection ? "1" : "0",
            ],
            logger: PredictionLog.prediction,
            level: .info
        )

        if wasHistoricalCorrection {
            PredictionDebug.event(
                "historical.correction",
                metadata: [
                    "date": normalizedEntryDate.formatted(.dateTime.year().month().day()),
                    "previousAnchor": previousAnchor.formatted(.dateTime.year().month().day()),
                ],
                logger: PredictionLog.prediction,
                level: .notice
            )
        }

        let isNewCycle = periodTrackingReconciler.rebuildPredictionGroundTruth(
            settings: settings,
            modelContext: modelContext,
            triggeringDate: entry.date,
            periodGapLimit: 2
        )
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            PredictionDebug.event(
                "period.save.persist.failed",
                metadata: [:],
                logger: PredictionLog.prediction,
                level: .error
            )
            throw SaveError.persistenceFailed
        }

        PredictionDebug.snapshot(
            source: "TodayViewModel.save",
            settings: settings,
            records: currentRecords(from: modelContext) ?? records
        )

        await healthKitManager.writeMenstrualFlowIfNeeded(
            entry: entry,
            isNewCycleStart: isNewCycle,
            enabled: settings.healthKitSyncEnabled
        )
    }

    private func syncExternalLayersIfNeeded(
        settings: CycleSettings,
        records: [CycleRecord],
        phase: CyclePhase,
        cycleDay: Int,
        trainingFocus: String,
        nextPeriodWindow: CycleCalculator.PredictionWindow?,
        nextOvulationWindow: CycleCalculator.PredictionWindow?
    ) {
        let signature = makeExternalSyncSignature(
            settings: settings,
            phase: phase,
            cycleDay: cycleDay,
            trainingFocus: trainingFocus,
            nextPeriodWindow: nextPeriodWindow,
            nextOvulationWindow: nextOvulationWindow
        )

        guard signature != lastExternalSyncSignature else {
            PredictionDebug.counter("TodayViewModel.externalSync.skippedSignature")
            return
        }

        lastExternalSyncSignature = signature
        PredictionDebug.event(
            "external.sync.triggered",
            metadata: [
                "phase": phase.rawValue,
                "cycleDay": "\(cycleDay)",
                "trainingFocus": trainingFocus,
                "periodWindow": describe(window: nextPeriodWindow),
                "ovulationWindow": describe(window: nextOvulationWindow),
            ],
            logger: PredictionLog.performance,
            level: .info
        )

        let widgetDidChange = WidgetDataManager.shared.updateWidgetData(
            phase: phase,
            cycleDay: cycleDay,
            trainingFocus: trainingFocus
        )

        if widgetDidChange {
            WidgetCenter.shared.reloadAllTimelines()
            PredictionDebug.event(
                "widget.reload.triggered",
                metadata: [
                    "phase": phase.rawValue,
                    "cycleDay": "\(cycleDay)",
                ],
                logger: PredictionLog.performance
            )
        } else {
            PredictionDebug.counter("TodayViewModel.widgetReload.skipped")
        }

        Task { @MainActor [settings, records] in
            do {
                try await NotificationManager.shared.scheduleCycleNotifications(settings: settings, records: records)
            } catch {
                PredictionDebug.event(
                    "notifications.schedule.failed.externalSync",
                    metadata: [
                        "notificationsEnabled": settings.notificationsEnabled ? "1" : "0",
                    ],
                    logger: PredictionLog.notifications,
                    level: .error
                )
            }
        }
    }

    private func makeExternalSyncSignature(
        settings: CycleSettings,
        phase: CyclePhase,
        cycleDay: Int,
        trainingFocus: String,
        nextPeriodWindow: CycleCalculator.PredictionWindow?,
        nextOvulationWindow: CycleCalculator.PredictionWindow?
    ) -> String {
        [
            settings.notificationsEnabled ? "1" : "0",
            phase.rawValue,
            "\(cycleDay)",
            trainingFocus,
            describe(window: nextPeriodWindow),
            describe(window: nextOvulationWindow),
        ].joined(separator: "|")
    }

    private func describe(window: CycleCalculator.PredictionWindow?) -> String {
        guard let window else {
            return "-"
        }

        return [
            window.earliestDate.formatted(.dateTime.year().month().day()),
            window.latestDate.formatted(.dateTime.year().month().day()),
            window.confidence.rawValue,
        ].joined(separator: ":")
    }

    private func currentRecords(from modelContext: ModelContext) -> [CycleRecord]? {
        try? modelContext.fetch(
            FetchDescriptor<CycleRecord>(
                sortBy: [SortDescriptor(\.startDate, order: .reverse)]
            )
        )
    }

    private func makeDailyDecision(
        workouts: [WorkoutEntry],
        weightSummary: BodyMetricAnalyzer.Summary?,
        recordsCount: Int = 0,
        snapshot: HealthKitManager.RecoverySnapshot? = nil
    ) -> DailyDecision {
        let powerWindowActive = calculator.isPowerWindow(cycleDay: cycleDay, cycleLength: cycleLength)
        let hasPRPattern = hasPowerWindowPRPattern(in: workouts)
        let hasStrongPattern = hasFollicularStrongPattern(in: workouts)
        let lutealRPEIncrease = lutealRPEIncrease(in: workouts)
        let hasRetentionSignal = hasRetentionSignal(in: weightSummary)

        // Recovery signals derived from HealthKit snapshot
        let isSleepDeprived: Bool
        let isHRVSuppressed: Bool
        let isRHRElevated: Bool

        if let snap = snapshot {
            isSleepDeprived = snap.averageSleepHours.map { $0 < 6.0 } ?? false
            if let hrv = snap.heartRateVariability, let baseline = snap.baselineHRV {
                isHRVSuppressed = hrv < baseline * 0.75
            } else {
                isHRVSuppressed = false
            }
            if let rhr = snap.restingHeartRate, let baseline = snap.baselineRHR {
                isRHRElevated = rhr > baseline * 1.10
            } else {
                isRHRElevated = false
            }
        } else {
            isSleepDeprived = false
            isHRVSuppressed = false
            isRHRElevated = false
        }

        var score = baseScore(for: currentPhase)

        if powerWindowActive {
            score += 1
        }

        if currentPhase == .follicular || currentPhase == .ovulation {
            if hasPRPattern {
                score += 1
            }

            if hasStrongPattern {
                score += 1
            }
        }

        if currentPhase == .luteal, lutealRPEIncrease != nil {
            score -= 1
        }

        if (currentPhase == .luteal || currentPhase == .menstruation), hasRetentionSignal {
            score -= 1
        }

        if isSleepDeprived {
            score -= 1
        }

        if isHRVSuppressed {
            score -= 2
        }

        if isRHRElevated {
            score -= 1
        }

        // Morning check-in subjective adjustment (-2…+2)
        score += activeCheckinScore

        // Feedback history: 2+ "tooHard" in this phase → -1; 2+ "tooEasy" → +1
        score += feedbackHistoryScore(for: currentPhase, workouts: workouts)

        if confidenceLevel == .low, score >= 2, hasPRPattern == false, hasStrongPattern == false {
            score -= 1
        }

        let kind: DailyDecision.Kind
        switch score {
        case 2...:
            kind = .push
        case ...(-1):
            kind = .recovery
        default:
            kind = .moderate
        }

        let hasRecoverySignal = isSleepDeprived || isHRVSuppressed || isRHRElevated
        let isAdjustedByCheckin = activeCheckinScore != 0
        let isPersonalized = hasPRPattern || hasStrongPattern || lutealRPEIncrease != nil || hasRetentionSignal || hasRecoverySignal
        let headline = decisionHeadline(for: kind, powerWindowActive: powerWindowActive)
        let explanation = decisionExplanation(
            for: kind,
            powerWindowActive: powerWindowActive,
            hasPRPattern: hasPRPattern,
            hasStrongPattern: hasStrongPattern,
            hasRetentionSignal: hasRetentionSignal,
            lutealRPEIncrease: lutealRPEIncrease
        )

        var signals = [DailyDecision.Signal(icon: currentPhase.symbolName, text: phaseSignalText())]

        if powerWindowActive {
            signals.append(
                DailyDecision.Signal(
                    icon: "sparkles",
                    text: String(localized: "today.decision.signal.powerWindow", defaultValue: "Power Window aktiv")
                )
            )
        }

        if hasPRPattern {
            signals.append(
                DailyDecision.Signal(
                    icon: "trophy.fill",
                    text: String(localized: "today.decision.signal.prPattern", defaultValue: "PRs häufen sich hier")
                )
            )
        }

        if hasStrongPattern {
            signals.append(
                DailyDecision.Signal(
                    icon: "bolt.fill",
                    text: String(localized: "today.decision.signal.follicularStrong", defaultValue: "Starke Sessions in dieser Phase")
                )
            )
        }

        if lutealRPEIncrease != nil, currentPhase == .luteal {
            signals.append(
                DailyDecision.Signal(
                    icon: "gauge.with.dots.needle.67percent",
                    text: String(localized: "today.decision.signal.lutealRPE", defaultValue: "Luteal-Workouts fühlen sich härter an")
                )
            )
        }

        if hasRetentionSignal {
            signals.append(
                DailyDecision.Signal(
                    icon: "water.waves",
                    text: String(localized: "today.decision.signal.retention", defaultValue: "Bloating- und Gewichts-Kontext")
                )
            )
        }

        if isSleepDeprived {
            signals.append(
                DailyDecision.Signal(
                    icon: "moon.zzz.fill",
                    text: String(localized: "today.decision.signal.sleepDeprived", defaultValue: "Wenig Schlaf heute Nacht")
                )
            )
        }

        if isHRVSuppressed {
            signals.append(
                DailyDecision.Signal(
                    icon: "waveform.path.ecg",
                    text: String(localized: "today.decision.signal.hrvSuppressed", defaultValue: "HRV deutlich unter deinem Schnitt")
                )
            )
        }

        if isRHRElevated {
            signals.append(
                DailyDecision.Signal(
                    icon: "heart.fill",
                    text: String(localized: "today.decision.signal.rhrElevated", defaultValue: "Ruhepuls übersteigt deinen Schnitt")
                )
            )
        }

        if isPersonalized == false, confidenceLevel == .low {
            signals.append(
                DailyDecision.Signal(
                    icon: "waveform.path.badge.minus",
                    text: String(localized: "today.decision.signal.lowConfidence", defaultValue: "Noch wenig persönlicher Verlauf")
                )
            )
        }

        if isAdjustedByCheckin {
            let icon = activeCheckinScore > 0 ? "face.smiling" : "face.dashed"
            let text = activeCheckinScore > 0
                ? String(localized: "today.decision.signal.checkinPositive", defaultValue: "Heute mehr Energie als üblich")
                : String(localized: "today.decision.signal.checkinNegative", defaultValue: "Heute weniger Energie als üblich")
            signals.insert(DailyDecision.Signal(icon: icon, text: text), at: 1)
        }

        return DailyDecision(
            kind: kind,
            headline: headline,
            explanation: explanation,
            supportingSignals: Array(signals.uniqued().prefix(3)),
            isPersonalized: isPersonalized,
            isAdjustedByCheckin: isAdjustedByCheckin,
            cyclesCount: recordsCount,
            trainingGoal: currentSettings?.trainingGoal ?? .generalFitness
        )
    }

    private func baseScore(for phase: CyclePhase) -> Int {
        switch phase {
        case .menstruation:
            return -2
        case .follicular:
            return 1
        case .ovulation:
            return 2
        case .luteal:
            return 0
        }
    }

    private func decisionExplanation(
        for kind: DailyDecision.Kind,
        powerWindowActive: Bool,
        hasPRPattern: Bool,
        hasStrongPattern: Bool,
        hasRetentionSignal: Bool,
        lutealRPEIncrease: Double?
    ) -> String {
        switch kind {
        case .push where powerWindowActive && (hasPRPattern || hasStrongPattern):
            return String(localized: "today.decision.explanation.push.personalized", defaultValue: "Power Window und dein bisheriger Verlauf sprechen heute für hohe Intensität statt Zurückhaltung.")
        case .push:
            return String(localized: "today.decision.explanation.push.phase", defaultValue: "Deine aktuelle Phase spricht für Kraft und Belastbarkeit. Wenn du dich stabil fühlst, darf die Session heute anspruchsvoller sein.")
        case .moderate where currentPhase == .luteal:
            return String(localized: "today.decision.explanation.moderate.luteal", defaultValue: "Halte die Intensitaet solide, aber vermeide unnoetigen Spitzenstress. Technik und planbares Volumen passen heute besser.")
        case .moderate where confidenceLevel == .low && hasPRPattern == false && hasStrongPattern == false:
            return String(localized: "today.decision.explanation.moderate.cautious", defaultValue: "Deine Datenlage ist noch zu dünn für ein klares Push-Signal. Trainiere heute lieber solide als maximal.")
        case .moderate:
            return String(localized: "today.decision.explanation.moderate.build", defaultValue: "Die Phase eignet sich fuer Aufbau, aber ohne klares Hoch. Sauberes Volumen ist heute sinnvoller als Maximum.")
        case .recovery where currentPhase == .menstruation:
            return String(localized: "today.decision.explanation.recovery.menstruation", defaultValue: "Dein Körper leistet heute bereits viel. Mobilität, Spaziergang oder ein bewusst leichteres Training passen besser als Spitzenlast.")
        case .recovery where hasRetentionSignal:
            return String(localized: "today.decision.explanation.recovery.retention", defaultValue: "Dein aktueller Körperkontext passt eher zu Wassereinlagerung und Bedarf nach Entlastung als zu einem harten Push.")
        case .recovery where lutealRPEIncrease != nil:
            return String(localized: "today.decision.explanation.recovery.luteal", defaultValue: "Dein Verlauf zeigt in diesem Abschnitt eher mehr Anstrengung und weniger Reserve. Heute ist Entlastung sinnvoller als Spitzenlast.")
        case .recovery:
            return String(localized: "today.decision.explanation.recovery.luteal", defaultValue: "Dein Verlauf zeigt in diesem Abschnitt eher mehr Anstrengung und weniger Reserve. Heute ist Entlastung sinnvoller als Spitzenlast.")
        }
    }

    private func decisionHeadline(for kind: DailyDecision.Kind, powerWindowActive: Bool) -> String {
        switch kind {
        case .push where powerWindowActive:
            return String(
                localized: "today.decision.headline.push.powerWindow",
                defaultValue: "Power Window aktiv. Guter Moment für PRs."
            )
        case .push:
            return kind.headline
        case .moderate:
            return kind.headline
        case .recovery:
            return kind.headline
        }
    }

    private func phaseSignalText() -> String {
        let cycleDayText = String(
            format: String(localized: "calendar.detail.cycleDay"),
            locale: .current,
            cycleDay
        )

        return "\(currentPhase.localizedName) • \(cycleDayText)"
    }

    private func hasPowerWindowPRPattern(in workouts: [WorkoutEntry]) -> Bool {
        let prWorkouts = workouts.filter(\.isPR)
        guard prWorkouts.count >= 3 else {
            return false
        }

        let powerWindowPRs = prWorkouts.filter {
            calculator.isPowerWindow(cycleDay: $0.cycleDay, cycleLength: cycleLength)
        }

        return Double(powerWindowPRs.count) / Double(prWorkouts.count) >= 0.4
    }

    private func hasFollicularStrongPattern(in workouts: [WorkoutEntry]) -> Bool {
        workouts.filter { $0.phase == .follicular && $0.feelRaw == WorkoutFeel.strong.rawValue }.count >= 3
    }

    private func lutealRPEIncrease(in workouts: [WorkoutEntry]) -> Double? {
        let lutealWorkouts = workouts.filter { $0.phase == .luteal && $0.rpe != nil }
        let otherWorkouts = workouts.filter { $0.phase != .luteal && $0.rpe != nil }

        guard lutealWorkouts.count >= 3, otherWorkouts.count >= 5 else {
            return nil
        }

        let avgLutealRPE = Double(lutealWorkouts.compactMap(\.rpe).reduce(0, +)) / Double(lutealWorkouts.count)
        let avgOtherRPE = Double(otherWorkouts.compactMap(\.rpe).reduce(0, +)) / Double(otherWorkouts.count)
        let difference = avgLutealRPE - avgOtherRPE

        return difference >= 1.0 ? difference : nil
    }

    private func feedbackHistoryScore(for phase: CyclePhase, workouts: [WorkoutEntry]) -> Int {
        let phaseWorkouts = workouts.filter { $0.phase == phase && $0.decisionFeedback != nil }
        guard phaseWorkouts.count >= 2 else { return 0 }
        let tooHardCount = phaseWorkouts.filter { $0.decisionFeedback == .tooHard }.count
        let tooEasyCount = phaseWorkouts.filter { $0.decisionFeedback == .tooEasy }.count
        if tooHardCount >= 2 { return -1 }
        if tooEasyCount >= 2 { return 1 }
        return 0
    }

    private func hasRetentionSignal(in summary: BodyMetricAnalyzer.Summary?) -> Bool {
        guard let summary else {
            return false
        }

        switch summary.retentionContext {
        case .likelyLutealRetention, .possibleLutealRetention, .possiblePeriodFluctuation:
            return true
        case .neutral:
            return false
        }
    }
}

private extension Array where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
