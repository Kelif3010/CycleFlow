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
                    return String(localized: "today.decision.kind.push", defaultValue: "Intensiv")
                case .moderate:
                    return String(localized: "today.decision.kind.moderate", defaultValue: "Moderat")
                case .recovery:
                    return String(localized: "today.decision.kind.recovery", defaultValue: "Erholung")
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
                    return String(localized: "today.decision.cta.push", defaultValue: "Schwere Sätze oder ein Bestleistungs-Versuch")
                case .moderate:
                    return String(localized: "today.decision.cta.moderate", defaultValue: "Kontrolliertes Volumen statt Maximum")
                case .recovery:
                    return String(localized: "today.decision.cta.recovery", defaultValue: "Mobilität, Spaziergang oder Entlastungswoche")
                }
            }

            /// Goal- and phase-specific workout suggestion (16 combinations: 4 goals × 4 phases).
            /// No absolute weight numbers — applicable for all fitness levels.
            func workoutSuggestion(for phase: CyclePhase, goal: TrainingGoal) -> String {
                switch (phase, goal) {
                case (.ovulation, .strength):
                    return "Compound-Schwerpunkt: Kniebeugen, Kreuzheben oder Bankdrücken — die beste Phase für schwere Sätze."
                case (.follicular, .strength):
                    return "Grundübungen mit Progressionsfokus: 4–5 Sätze, 4–6 Wiederholungen. Volumen schrittweise aufbauen."
                case (.luteal, .strength):
                    return "Technisch saubere Sätze ohne Bestleistungsdruck — Qualität über Quantität, ein bis zwei Wiederholungen im Tank lassen."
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

    struct RecoveryDetailData {
        let sleepHours: Double?
        let sleepComparisonMinutes: Int?
        let deepSleepPercentage: Int?
        let hrvValue: Double?
        let restingHeartRate: Double?
        let dailyLoadScore: Int? // 1-10 or localized description
        let loadTrend: String?
    }

    private struct NutritionSignalCounts {
        var symptomCycles: [Symptom: Int] = [:]
        var moodSwingCycles: Int = 0
        var heavyFlowCycles: Int = 0
    }

    private struct DailyHealthSignals {
        var hasShortSleep: Bool = false
        var hasIrregularSleep: Bool = false
        var hasHighDailyLoad: Bool = false
        var hasPoorSleepCheckin: Bool = false
        var hasHighStressCheckin: Bool = false
        var hasLowDeepSleep: Bool = false
    }

    private enum RecoveryReadinessState {
        case stable
        case neutral
        case strained
    }

    private struct FeedbackLearningSignals {
        var scoreAdjustment: Int = 0
        var similarDaysOftenTooIntense: Bool = false
        var powerWindowWorksWithStableRecovery: Bool = false
        var unstablePowerWindowNeedsCaution: Bool = false
    }

    private let calculator = CycleCalculator()
    private let periodTrackingReconciler = PeriodTrackingReconciler()
    private let bodyMetricAnalyzer = BodyMetricAnalyzer()
    private var lastExternalSyncSignature: String?
    private var activeCheckinScore: Int = 0
    /// Hash of the last inputs passed to update(). Guards against recomputing
    /// when the View re-appears on tab switch but data hasn't changed.
    private var lastUpdateInputHash: Int?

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
    private var healthContext: DailyHealthContext?

    var recoveryDetailData: RecoveryDetailData {
        let sleep = healthContext?.sleepDurationHours
        let avgSleep = recoverySnapshot?.averageSleepHours
        let sleepComp = (sleep != nil && avgSleep != nil)
            ? Int((sleep! - avgSleep!) * 60)
            : nil
        
        let deepSleep = healthContext?.deepSleepMinutes
        let deepPercent = (sleep != nil && sleep! > 0 && deepSleep != nil)
            ? Int((deepSleep! / (sleep! * 60)) * 100)
            : nil

        return RecoveryDetailData(
            sleepHours: sleep,
            sleepComparisonMinutes: sleepComp,
            deepSleepPercentage: deepPercent,
            hrvValue: healthContext?.heartRateVariability,
            restingHeartRate: healthContext?.restingHeartRate,
            dailyLoadScore: nil,
            loadTrend: nil
        )
    }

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
        metrics: [BodyMetric] = [],
        dailyHealthContexts: [DailyHealthContext] = []
    ) {
        var hasher = Hasher()
        hasher.combine(settings.dataIntegritySignature)
        hasher.combine(records.count)
        for r in records { hasher.combine(r.predictionStateSignature) }
        hasher.combine(entries.count)
        hasher.combine(workouts.count)
        hasher.combine(metrics.count)
        hasher.combine(dailyHealthContexts.count)
        let inputHash = hasher.finalize()
        guard inputHash != lastUpdateInputHash else {
            PredictionDebug.event(
                "TodayViewModel.update.skipped",
                metadata: ["reason": "sameInput"],
                logger: PredictionLog.performance
            )
            return
        }
        lastUpdateInputHash = inputHash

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
            self.healthContext = dailyHealthContexts.first { Calendar.current.isDate($0.date, inSameDayAs: referenceDate) }
            
            dailyDecision = makeDailyDecision(
                workouts: workouts,
                weightSummary: weightSummary,
                recordsCount: records.filter { $0.source != "seed" }.count,
                snapshot: recoverySnapshot,
                dailyHealthContexts: dailyHealthContexts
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
        records: [CycleRecord],
        dailyHealthContexts: [DailyHealthContext] = []
    ) {
        recoverySnapshot = snapshot
        weightSummary = bodyMetricAnalyzer.summary(from: metrics)
        let today = Calendar.current.startOfDay(for: .now)
        self.healthContext = dailyHealthContexts.first { Calendar.current.isDate($0.date, inSameDayAs: today) }
        
        dailyDecision = makeDailyDecision(
            workouts: workouts,
            weightSummary: weightSummary,
            recordsCount: records.filter { $0.source != "seed" }.count,
            snapshot: snapshot,
            dailyHealthContexts: dailyHealthContexts
        )
    }

    /// Reload today's check-in data and rebuild the daily decision.
    /// Called from TodayScreen after the user completes or skips the check-in.
    func applyCheckin(
        workouts: [WorkoutEntry],
        metrics: [BodyMetric],
        records: [CycleRecord],
        dailyHealthContexts: [DailyHealthContext] = []
    ) {
        activeCheckinScore = MorningCheckinViewModel.todaysData()?.decisionScore ?? 0
        shouldShowCheckin = MorningCheckinViewModel.shouldShowCheckin()
        weightSummary = bodyMetricAnalyzer.summary(from: metrics)
        let today = Calendar.current.startOfDay(for: .now)
        self.healthContext = dailyHealthContexts.first { Calendar.current.isDate($0.date, inSameDayAs: today) }
        
        dailyDecision = makeDailyDecision(
            workouts: workouts,
            weightSummary: weightSummary,
            recordsCount: records.filter { $0.source != "seed" }.count,
            snapshot: recoverySnapshot,
            dailyHealthContexts: dailyHealthContexts
        )
    }

    private func makeNutritionRecommendation(
        phase: CyclePhase,
        entries: [CycleEntry],
        records: [CycleRecord],
        referenceDate: Date
    ) -> NutritionRecommendation {
        // Today's checkin symptoms take priority: immediate, real-time signal
        if let checkin = MorningCheckinViewModel.todaysData(), !checkin.symptoms.isEmpty {
            for tip in phase.nutritionTips {
                guard let relatedSymptom = tip.relatedSymptom,
                      checkin.symptoms.contains(relatedSymptom) else { continue }
                let context = String(
                    localized: "nutrition.card.personalized.context.checkin_symptom",
                    defaultValue: "Du hast heute \(relatedSymptom.localizedName) erwähnt — dieser Tipp passt deshalb besonders gut."
                )
                return NutritionRecommendation(tip: tip, context: context)
            }
        }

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
                context: nutritionContext(for: tip, counts: counts)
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

            let hasHeavyFlow = cycleEntries.contains { $0.flow == .heavy || $0.flow == .veryHeavy }
            if hasHeavyFlow {
                counts.heavyFlowCycles += 1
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
            if tip.id == "men_iron" {
                return max(counts.symptomCycles[symptom, default: 0], counts.heavyFlowCycles)
            }
            return counts.symptomCycles[symptom, default: 0]
        }

        if tip.id == "lut_b6" {
            return counts.moodSwingCycles
        }

        return 0
    }

    private func nutritionContext(for tip: NutritionTip, counts: NutritionSignalCounts) -> String? {
        switch tip.id {
        case "men_iron":
            if counts.heavyFlowCycles >= 2 && counts.heavyFlowCycles >= counts.symptomCycles[.fatigue, default: 0] {
                return String(
                    localized: "nutrition.card.personalized.context.heavy_flow",
                    defaultValue: "Weil du in den letzten 3 Zyklen öfter stärkere Blutungen hattest, ist Eisen-Versorgung heute besonders relevant."
                )
            }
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
        snapshot: HealthKitManager.RecoverySnapshot? = nil,
        dailyHealthContexts: [DailyHealthContext] = []
    ) -> DailyDecision {
        let powerWindowActive = calculator.isPowerWindow(cycleDay: cycleDay, cycleLength: cycleLength)
        let hasBestPerformancePattern = hasPowerWindowPRPattern(in: workouts)
        let hasStrongPattern = hasFollicularStrongPattern(in: workouts)
        let lutealPerceivedEffortIncrease = lutealRPEIncrease(in: workouts)
        let hasRetentionSignal = hasRetentionSignal(in: weightSummary)
        let dailyHealthSignals = dailyHealthSignals(from: dailyHealthContexts)
        let feedbackLearningSignals = feedbackLearningSignals(
            workouts: workouts,
            dailyHealthContexts: dailyHealthContexts
        )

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
            if hasBestPerformancePattern {
                score += 1
            }

            if hasStrongPattern {
                score += 1
            }
        }

        if currentPhase == .luteal, lutealPerceivedEffortIncrease != nil {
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

        if dailyHealthSignals.hasShortSleep {
            score -= 1
        }

        if dailyHealthSignals.hasIrregularSleep {
            score -= 1
        }

        if dailyHealthSignals.hasHighDailyLoad {
            score -= 1
        }

        if dailyHealthSignals.hasPoorSleepCheckin {
            score -= 1
        }

        if dailyHealthSignals.hasHighStressCheckin {
            score -= 1
        }

        if dailyHealthSignals.hasLowDeepSleep {
            score -= 1
        }

        // Morning check-in subjective adjustment (-2…+2)
        score += activeCheckinScore

        // Feedback history: mehrere Rückmeldungen in dieser Phase verschieben die Empfehlung leicht.
        score += feedbackHistoryScore(for: currentPhase, workouts: workouts)
        score += feedbackLearningSignals.scoreAdjustment

        if confidenceLevel == .low, score >= 2, hasBestPerformancePattern == false, hasStrongPattern == false {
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
        let hasDailyHealthPattern = dailyHealthSignals.hasShortSleep
            || dailyHealthSignals.hasIrregularSleep
            || dailyHealthSignals.hasHighDailyLoad
            || dailyHealthSignals.hasPoorSleepCheckin
            || dailyHealthSignals.hasHighStressCheckin
        let hasLearnedRecommendationPattern = feedbackLearningSignals.similarDaysOftenTooIntense
            || feedbackLearningSignals.powerWindowWorksWithStableRecovery
            || feedbackLearningSignals.unstablePowerWindowNeedsCaution
        let isPersonalized = hasBestPerformancePattern
            || hasStrongPattern
            || lutealPerceivedEffortIncrease != nil
            || hasRetentionSignal
            || hasRecoverySignal
            || hasDailyHealthPattern
            || hasLearnedRecommendationPattern
        let headline = decisionHeadline(for: kind, powerWindowActive: powerWindowActive)
        let explanation = decisionExplanation(
            for: kind,
            powerWindowActive: powerWindowActive,
            hasBestPerformancePattern: hasBestPerformancePattern,
            hasStrongPattern: hasStrongPattern,
            hasRetentionSignal: hasRetentionSignal,
            lutealPerceivedEffortIncrease: lutealPerceivedEffortIncrease,
            dailyHealthSignals: dailyHealthSignals,
            feedbackLearningSignals: feedbackLearningSignals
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

        if hasBestPerformancePattern {
            signals.append(
                DailyDecision.Signal(
                    icon: "trophy.fill",
                    text: String(localized: "today.decision.signal.bestPerformancePattern", defaultValue: "Bestleistungen häufen sich hier")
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

        if lutealPerceivedEffortIncrease != nil, currentPhase == .luteal {
            signals.append(
                DailyDecision.Signal(
                    icon: "gauge.with.dots.needle.67percent",
                    text: String(localized: "today.decision.signal.lutealPerceivedEffort", defaultValue: "Trainings fühlen sich in der Lutealphase oft anstrengender an")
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
                    text: String(localized: "today.decision.signal.sleepDeprived", defaultValue: "Wenig Schlaf in den letzten Nächten")
                )
            )
        }

        if dailyHealthSignals.hasLowDeepSleep {
            signals.append(
                DailyDecision.Signal(
                    icon: "bed.double.fill",
                    text: String(localized: "today.decision.signal.lowDeepSleep", defaultValue: "Wenig Tiefschlaf letzte Nacht — Erholung möglicherweise eingeschränkt")
                )
            )
        }

        if isHRVSuppressed {
            signals.append(
                DailyDecision.Signal(
                    icon: "waveform.path.ecg",
                    text: String(localized: "today.decision.signal.heartRateVariabilitySuppressed", defaultValue: "Deine Herzfrequenzvariabilität liegt deutlich unter deinem üblichen Wert")
                )
            )
        }

        if isRHRElevated {
            signals.append(
                DailyDecision.Signal(
                    icon: "heart.fill",
                    text: String(localized: "today.decision.signal.restingHeartRateElevated", defaultValue: "Dein Ruhepuls liegt über deinem üblichen Wert")
                )
            )
        }

        if dailyHealthSignals.hasIrregularSleep {
            signals.append(
                DailyDecision.Signal(
                    icon: "bed.double.fill",
                    text: String(localized: "today.decision.signal.irregularSleep", defaultValue: "Dein Schlafrhythmus war zuletzt unregelmäßig")
                )
            )
        }

        if dailyHealthSignals.hasHighDailyLoad {
            signals.append(
                DailyDecision.Signal(
                    icon: "figure.walk",
                    text: String(localized: "today.decision.signal.highDailyLoad", defaultValue: "Gestern war deine Alltagsbelastung höher als üblich")
                )
            )
        }

        if dailyHealthSignals.hasPoorSleepCheckin {
            signals.append(
                DailyDecision.Signal(
                    icon: "moon.stars.fill",
                    text: String(localized: "today.decision.signal.sleepCheckin", defaultValue: "Dein Check-in zeigt heute schlechte Schlafqualität")
                )
            )
        }

        if dailyHealthSignals.hasHighStressCheckin {
            signals.append(
                DailyDecision.Signal(
                    icon: "exclamationmark.circle.fill",
                    text: String(localized: "today.decision.signal.stressCheckin", defaultValue: "Dein Check-in zeigt heute erhöhten Stress")
                )
            )
        }

        if feedbackLearningSignals.similarDaysOftenTooIntense {
            signals.append(
                DailyDecision.Signal(
                    icon: "arrow.trianglehead.clockwise.circle.fill",
                    text: String(localized: "today.decision.signal.learnedCaution", defaultValue: "Ähnliche Tage waren bei dir zuletzt öfter zu intensiv")
                )
            )
        }

        if feedbackLearningSignals.powerWindowWorksWithStableRecovery {
            signals.append(
                DailyDecision.Signal(
                    icon: "sparkles.rectangle.stack.fill",
                    text: String(localized: "today.decision.signal.learnedPowerWindowSupport", defaultValue: "Mit stabiler Erholung funktioniert dein Power Window besonders gut")
                )
            )
        }

        if feedbackLearningSignals.unstablePowerWindowNeedsCaution {
            signals.append(
                DailyDecision.Signal(
                    icon: "figure.walk.motion.trianglebadge.exclamationmark",
                    text: String(localized: "today.decision.signal.learnedPowerWindowCaution", defaultValue: "Im Power Window brauchst du bei wenig Erholung eher Zurückhaltung")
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
        hasBestPerformancePattern: Bool,
        hasStrongPattern: Bool,
        hasRetentionSignal: Bool,
        lutealPerceivedEffortIncrease: Double?,
        dailyHealthSignals: DailyHealthSignals,
        feedbackLearningSignals: FeedbackLearningSignals
    ) -> String {
        switch kind {
        case .push where powerWindowActive && (hasBestPerformancePattern || hasStrongPattern):
            return String(localized: "today.decision.explanation.push.personalized", defaultValue: "Power Window und dein bisheriger Verlauf sprechen heute für hohe Intensität statt Zurückhaltung.")
        case .push:
            return String(localized: "today.decision.explanation.push.phase", defaultValue: "Deine aktuelle Phase spricht für Kraft und Belastbarkeit. Wenn du dich stabil fühlst, darf die Session heute anspruchsvoller sein.")
        case .moderate where feedbackLearningSignals.similarDaysOftenTooIntense:
            return String(localized: "today.decision.explanation.moderate.learnedCaution", defaultValue: "An ähnlichen Tagen war die Belastung bei dir zuletzt öfter zu hoch. Heute passt deshalb eine kontrollierte Einheit besser.")
        case .moderate where dailyHealthSignals.hasIrregularSleep || dailyHealthSignals.hasHighDailyLoad:
            return String(localized: "today.decision.explanation.moderate.recoveryContext", defaultValue: "Dein Schlaf- oder Belastungskontext spricht heute eher für eine kontrollierte Einheit als für ein Maximum.")
        case .moderate where currentPhase == .luteal:
            return String(localized: "today.decision.explanation.moderate.luteal", defaultValue: "Halte die Intensität solide, aber vermeide unnötigen Spitzenstress. Technik und planbares Volumen passen heute besser.")
        case .moderate where confidenceLevel == .low && hasBestPerformancePattern == false && hasStrongPattern == false:
            return String(localized: "today.decision.explanation.moderate.cautious", defaultValue: "Deine Datenlage ist noch zu dünn für ein klares Push-Signal. Trainiere heute lieber solide als maximal.")
        case .moderate:
            return String(localized: "today.decision.explanation.moderate.build", defaultValue: "Die Phase eignet sich für Aufbau, aber ohne klares Hoch. Sauberes Volumen ist heute sinnvoller als Maximum.")
        case .recovery where currentPhase == .menstruation:
            return String(localized: "today.decision.explanation.recovery.menstruation", defaultValue: "Dein Körper leistet heute bereits viel. Mobilität, Spaziergang oder ein bewusst leichteres Training passen besser als Spitzenlast.")
        case .recovery where feedbackLearningSignals.unstablePowerWindowNeedsCaution:
            return String(localized: "today.decision.explanation.recovery.learnedPowerWindowCaution", defaultValue: "Dein Verlauf zeigt, dass selbst starke Phasen bei zu wenig Erholung schnell zu viel werden. Heute ist Entlastung sinnvoller.")
        case .recovery where feedbackLearningSignals.similarDaysOftenTooIntense:
            return String(localized: "today.decision.explanation.recovery.learnedCaution", defaultValue: "Ähnliche Tage waren bei dir zuletzt öfter zu intensiv. Ein leichterer Tag schützt heute eher deine Erholung.")
        case .recovery where hasRetentionSignal:
            return String(localized: "today.decision.explanation.recovery.retention", defaultValue: "Dein aktueller Körperkontext passt eher zu Wassereinlagerung und Bedarf nach Entlastung als zu einem harten Push.")
        case .recovery where dailyHealthSignals.hasPoorSleepCheckin || dailyHealthSignals.hasHighStressCheckin:
            return String(localized: "today.decision.explanation.recovery.checkin", defaultValue: "Dein heutiger Check-in zeigt wenig Erholung. Ein leichterer Tag passt deshalb besser als Spitzenbelastung.")
        case .recovery where dailyHealthSignals.hasShortSleep || dailyHealthSignals.hasIrregularSleep || dailyHealthSignals.hasHighDailyLoad:
            return String(localized: "today.decision.explanation.recovery.healthContext", defaultValue: "Dein Schlaf- und Belastungskontext spricht heute eher für Entlastung als für Druck.")
        case .recovery where lutealPerceivedEffortIncrease != nil:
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
                defaultValue: "Power Window aktiv. Guter Moment für Bestleistungen."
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

    private func dailyHealthSignals(from contexts: [DailyHealthContext]) -> DailyHealthSignals {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let todayContext = contexts.first { calendar.isDate($0.date, inSameDayAs: today) }
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        let previousDayContext = contexts.first { calendar.isDate($0.date, inSameDayAs: yesterday) }
        let priorLoadContexts = contexts
            .filter { calendar.startOfDay(for: $0.date) < yesterday }
            .sorted { $0.date < $1.date }
            .suffix(14)

        let usualSteps = median(of: priorLoadContexts.compactMap(\.stepCount))
        let usualDistance = median(of: priorLoadContexts.compactMap(\.walkingRunningDistanceKilometers))
        let usualActiveEnergy = median(of: priorLoadContexts.compactMap(\.activeEnergyKilocalories))

        let stepLoadHigh: Bool
        if let currentSteps = previousDayContext?.stepCount, let usualSteps, usualSteps >= 4000 {
            stepLoadHigh = currentSteps >= usualSteps * 1.35
        } else {
            stepLoadHigh = false
        }

        let distanceLoadHigh: Bool
        if let currentDistance = previousDayContext?.walkingRunningDistanceKilometers, let usualDistance, usualDistance >= 2 {
            distanceLoadHigh = currentDistance >= usualDistance * 1.3
        } else {
            distanceLoadHigh = false
        }

        let activeEnergyHigh: Bool
        if let currentActiveEnergy = previousDayContext?.activeEnergyKilocalories, let usualActiveEnergy, usualActiveEnergy >= 150 {
            activeEnergyHigh = currentActiveEnergy >= usualActiveEnergy * 1.25
        } else {
            activeEnergyHigh = false
        }

        let checkin = MorningCheckinViewModel.todaysData()

        // Low deep sleep: total sleep present but deep sleep < 45 min
        let hasLowDeepSleep: Bool
        if let deep = todayContext?.deepSleepMinutes, let totalHours = todayContext?.sleepDurationHours, totalHours >= 4 {
            hasLowDeepSleep = deep < 45
        } else {
            hasLowDeepSleep = false
        }

        return DailyHealthSignals(
            hasShortSleep: (todayContext?.sleepDurationHours ?? 0) > 0 && (todayContext?.sleepDurationHours ?? 0) < 6,
            hasIrregularSleep: (todayContext?.sleepConsistencyScore ?? 100) < 65,
            hasHighDailyLoad: stepLoadHigh || distanceLoadHigh || activeEnergyHigh,
            hasPoorSleepCheckin: (checkin?.sleepQuality ?? 3) <= 2,
            hasHighStressCheckin: (checkin?.stressLevel ?? 3) >= 4,
            hasLowDeepSleep: hasLowDeepSleep
        )
    }

    private func feedbackLearningSignals(
        workouts: [WorkoutEntry],
        dailyHealthContexts: [DailyHealthContext]
    ) -> FeedbackLearningSignals {
        let calendar = Calendar.current
        let contextsByDay = Dictionary(
            uniqueKeysWithValues: dailyHealthContexts.map { (calendar.startOfDay(for: $0.date), $0) }
        )
        let historicalCheckins = MorningCheckinViewModel.storedRecords(limit: 180)
        let checkinsByDay = Dictionary(
            uniqueKeysWithValues: historicalCheckins.map { (calendar.startOfDay(for: $0.date), $0.data) }
        )
        let today = calendar.startOfDay(for: .now)
        let currentState = recoveryReadinessState(
            for: today,
            contextsByDay: contextsByDay,
            allContexts: dailyHealthContexts,
            checkinsByDay: checkinsByDay
        )

        let workoutsWithFeedback = workouts.filter { $0.decisionFeedback != nil }
        let similarStrainedTooIntenseCount = workoutsWithFeedback.filter { workout in
            guard workout.decisionFeedback == .tooHard else {
                return false
            }

            let state = recoveryReadinessState(
                for: calendar.startOfDay(for: workout.date),
                contextsByDay: contextsByDay,
                allContexts: dailyHealthContexts,
                checkinsByDay: checkinsByDay
            )
            return state == .strained
        }.count

        let stablePowerWindowSuccessCount = workouts.filter { workout in
            let workoutDay = calendar.startOfDay(for: workout.date)
            let state = recoveryReadinessState(
                for: workoutDay,
                contextsByDay: contextsByDay,
                allContexts: dailyHealthContexts,
                checkinsByDay: checkinsByDay
            )

            guard state == .stable,
                  calculator.isPowerWindow(cycleDay: workout.cycleDay, cycleLength: cycleLength) else {
                return false
            }

            return workout.decisionFeedback == .justRight
                || workout.decisionFeedback == .tooEasy
                || workout.isPR
                || workout.feelRaw == WorkoutFeel.strong.rawValue
        }.count

        let strainedPowerWindowTooIntenseCount = workoutsWithFeedback.filter { workout in
            guard workout.decisionFeedback == .tooHard,
                  calculator.isPowerWindow(cycleDay: workout.cycleDay, cycleLength: cycleLength) else {
                return false
            }

            let state = recoveryReadinessState(
                for: calendar.startOfDay(for: workout.date),
                contextsByDay: contextsByDay,
                allContexts: dailyHealthContexts,
                checkinsByDay: checkinsByDay
            )
            return state == .strained
        }.count

        var result = FeedbackLearningSignals()

        if currentState == .strained && similarStrainedTooIntenseCount >= 2 {
            result.scoreAdjustment -= 1
            result.similarDaysOftenTooIntense = true
        }

        let powerWindowActive = calculator.isPowerWindow(cycleDay: cycleDay, cycleLength: cycleLength)
        if powerWindowActive && currentState == .stable && stablePowerWindowSuccessCount >= 2 {
            result.scoreAdjustment += 1
            result.powerWindowWorksWithStableRecovery = true
        }

        if powerWindowActive && currentState == .strained && strainedPowerWindowTooIntenseCount >= 2 {
            result.scoreAdjustment -= 1
            result.unstablePowerWindowNeedsCaution = true
        }

        return result
    }

    private func recoveryReadinessState(
        for day: Date,
        contextsByDay: [Date: DailyHealthContext],
        allContexts: [DailyHealthContext],
        checkinsByDay: [Date: MorningCheckinData]
    ) -> RecoveryReadinessState {
        let calendar = Calendar.current
        let normalizedDay = calendar.startOfDay(for: day)
        let context = contextsByDay[normalizedDay]
        let checkin = checkinsByDay[normalizedDay]
        let highPreviousDayLoad = hasHighPreviousDayLoad(
            before: normalizedDay,
            contextsByDay: contextsByDay,
            allContexts: allContexts
        )

        let shortSleep = (context?.sleepDurationHours ?? 0) > 0 && (context?.sleepDurationHours ?? 0) < 6.5
        let irregularSleep = (context?.sleepConsistencyScore ?? 100) < 70
        let poorSleepCheckin = (checkin?.sleepQuality ?? 3) <= 2
        let highStressCheckin = (checkin?.stressLevel ?? 3) >= 4
        let hasPain = checkin?.hasPain ?? false
        let lowReadiness = checkin?.readiness == .low

        if shortSleep || irregularSleep || poorSleepCheckin || highStressCheckin || hasPain || lowReadiness || highPreviousDayLoad {
            return .strained
        }

        let enoughSleep = (context?.sleepDurationHours ?? 0) >= 7
        let steadySleep = (context?.sleepConsistencyScore ?? 0) >= 75
        let lowStress = (checkin?.stressLevel ?? 2) <= 2
        let goodSleepCheckin = (checkin?.sleepQuality ?? 4) >= 4
        let readinessGood = checkin?.readiness == .high || checkin?.readiness == .medium || checkin == nil

        if enoughSleep && steadySleep && lowStress && goodSleepCheckin && readinessGood && highPreviousDayLoad == false {
            return .stable
        }

        return .neutral
    }

    private func hasHighPreviousDayLoad(
        before day: Date,
        contextsByDay: [Date: DailyHealthContext],
        allContexts: [DailyHealthContext]
    ) -> Bool {
        let calendar = Calendar.current
        guard let previousDay = calendar.date(byAdding: .day, value: -1, to: day).map({ calendar.startOfDay(for: $0) }),
              let previousContext = contextsByDay[previousDay] else {
            return false
        }

        let priorContexts = allContexts
            .filter { calendar.startOfDay(for: $0.date) < previousDay }
            .sorted { $0.date < $1.date }
            .suffix(14)

        let stepBaseline = median(of: priorContexts.compactMap(\.stepCount))
        let activeEnergyBaseline = median(of: priorContexts.compactMap(\.activeEnergyKilocalories))

        let highSteps = stepBaseline.map { baseline in
            baseline >= 4000 && (previousContext.stepCount ?? 0) >= baseline * 1.3
        } ?? false
        let highActiveEnergy = activeEnergyBaseline.map { baseline in
            baseline >= 150 && (previousContext.activeEnergyKilocalories ?? 0) >= baseline * 1.25
        } ?? false

        return highSteps || highActiveEnergy
    }

    private func median(of values: [Double]) -> Double? {
        guard values.isEmpty == false else {
            return nil
        }

        let sortedValues = values.sorted()
        let middleIndex = sortedValues.count / 2

        if sortedValues.count.isMultiple(of: 2) {
            return (sortedValues[middleIndex - 1] + sortedValues[middleIndex]) / 2
        }

        return sortedValues[middleIndex]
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
