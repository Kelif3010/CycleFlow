import Foundation
import Observation
import SwiftUI
import SwiftData

@MainActor
@Observable
final class InsightsViewModel {
    private let bodyMetricAnalyzer = BodyMetricAnalyzer()
    
    // MARK: - Coach UI Models
    
    struct CoachInsight {
        let title: String
        let message: String
        let phase: CyclePhase
    }
    
    struct PhaseStructure: Identifiable {
        let phase: CyclePhase
        let focusLabel: String
        let isCurrent: Bool
        var id: CyclePhase { phase }
    }
    
    struct PerformanceMetrics {
        let strength: Double // 0.0 - 1.0
        let endurance: Double // 0.0 - 1.0
        let recovery: Double // 0.0 - 1.0
    }
    
    struct CycleEvent: Identifiable {
        let id = UUID()
        let title: String
        let dateLabel: String
        let daysUntil: Int
        let type: EventType
        let isPowerWindow: Bool
        
        enum EventType {
            case period
            case ovulation
            case powerWindow
        }
    }
    
    struct Recommendation {
        let title: String
        let subtitle: String
        let icon: String
        let type: RecommendationType
        
        enum RecommendationType {
            case trainHard
            case activeRecovery
            case rest
        }
    }
    
    struct PersonalInsight: Identifiable {
        let id = UUID()
        let title: String
        let message: String
        let icon: String
        let color: Color
        let importance: Importance
        let phase: CyclePhase?

        enum Importance {
            case high, medium, low
        }
    }

    // MARK: - Legacy / Data Models
    
    struct Stat: Identifiable {
        let title: String
        let value: String
        var id: String { title }
    }

    struct EnergyPoint: Identifiable {
        let date: Date
        let dayIndex: Int // 0...29
        let energyScore: Int
        let phase: CyclePhase
        let isCurrentDay: Bool
        var id: Date { date }
    }

    struct WorkoutPhasePoint: Identifiable {
        let phase: CyclePhase
        let workouts: Int
        let averageDurationMinutes: Double
        let averageEnergyKcal: Double?
        let averageHeartRate: Double?
        let averageRPE: Double?
        let topSessions: Int
        let strongCount: Int
        let normalCount: Int
        let weakCount: Int
        var id: CyclePhase { phase }
    }
    
    struct WorkoutInsight: Identifiable {
        let title: String
        let message: String
        let phase: CyclePhase?
        var id: String { "\(title)-\(message)" }
    }

    struct WeightChartPoint: Identifiable {
        let id: UUID
        let date: Date
        let weightKg: Double
        let phase: CyclePhase
        let isBloated: Bool
    }

    struct FeedbackAccuracy: Identifiable {
        let phase: CyclePhase
        let totalFeedbacks: Int
        let justRightCount: Int
        var id: CyclePhase { phase }
        var accuracy: Double { Double(justRightCount) / Double(totalFeedbacks) }
    }

    struct MesoBlock: Identifiable {
        let id = UUID()
        /// 1-based block number (corresponds to Menstruation=1, Follicular=2, Ovulation=3, Luteal=4)
        let blockNumber: Int
        let phase: CyclePhase
        /// Short training focus, e.g. "Deload", "Aufbau", "Peak", "Erhalt"
        let focusLabel: String
        /// One-line training directive
        let trainingDirective: String
        /// Start day (1-based) within the cycle
        let cycleDayStart: Int
        /// End day (1-based) within the cycle
        let cycleDayEnd: Int
        /// Whether today falls in this block
        let isCurrentBlock: Bool

        var durationDays: Int { max(1, cycleDayEnd - cycleDayStart + 1) }
    }

    struct SymptomPattern: Identifiable {
        let id = UUID()
        let symptom: Symptom
        /// Start day (1-based) of the most frequent 3-day window
        let peakWindowStart: Int
        /// End day of the 3-day window
        let peakWindowEnd: Int
        /// Fraction of total cycles where this symptom appeared in the window (0.0–1.0)
        let frequency: Double
        /// Number of cycles with symptom in window
        let matchingCycles: Int
        /// Total cycles that contained any symptom entry (denominator)
        let totalCycles: Int
    }

    struct PredictionAccuracy {
        enum Quality {
            case veryPrecise // < 1 day
            case good        // 1–3 days
            case building    // > 3 days
        }

        let averageDeviationDays: Double
        let predictionCount: Int

        var quality: Quality {
            if averageDeviationDays < 1 { return .veryPrecise }
            if averageDeviationDays <= 3 { return .good }
            return .building
        }
    }

    struct CycleSummary {
        let label: String
        let startDate: Date
        /// nil for the current (ongoing) cycle
        let length: Int?
        let periodDuration: Int
        let workoutCount: Int
        let averageRPE: Double?
        /// 1–5 energy scale from CycleEntries
        let averageEnergy: Double?
    }

    struct CycleComparison {
        let current: CycleSummary
        let last: CycleSummary
        /// average of all completed cycles; nil if < 2 completed
        let average: CycleSummary?
    }

    // MARK: - Properties

    private let calculator = CycleCalculator()
    /// Hash of the last inputs passed to update(). Guards against recomputing
    /// when the View re-appears on tab switch but data hasn't changed.
    private var lastUpdateInputHash: Int?

    // New Coach Properties
    var currentPhaseInsight: CoachInsight?
    var cycleBlueprint: [PhaseStructure] = []
    var performanceMetrics: PerformanceMetrics?
    var cycleEvents: [CycleEvent] = []
    var smartRecommendation: Recommendation?
    var energyForecast: [EnergyPoint] = []
    var personalInsights: [PersonalInsight] = []
    var weightContextSummary: BodyMetricAnalyzer.Summary?
    var symptomPatterns: [SymptomPattern] = []
    /// Number of cycles with symptom data — used for zero state messages
    var symptomDataCycleCount: Int = 0
    var mesoBlocks: [MesoBlock] = []
    var weightChartPoints: [WeightChartPoint] = []
    var feedbackAccuracy: [FeedbackAccuracy] = []
    var predictionAccuracy: PredictionAccuracy? = nil
    var cycleComparison: CycleComparison? = nil

    // Legacy / Chart Properties (kept for detailed analysis and tests)
    var stats: [Stat] = []
    var workoutByPhase: [WorkoutPhasePoint] = []
    
    // MARK: - Legacy Compatibility (Tests)
    
    var workoutRPEByPhase: [WorkoutPhasePoint] {
        workoutByPhase.filter { $0.averageRPE != nil }
    }
    
    var workoutInsights: [WorkoutInsight] {
        personalInsights.map { WorkoutInsight(title: $0.title, message: $0.message, phase: $0.phase) }
    }
    
    var prPredictionInsight: WorkoutInsight? {
        if let pr = personalInsights.first(where: { $0.icon == "trophy.fill" }) {
            return WorkoutInsight(title: pr.title, message: pr.message, phase: pr.phase)
        }
        return nil
    }
    
    struct PhaseDetail {
        let phase: CyclePhase
        let rangeLabel: String
        let phaseDurationDays: Int
        let workouts: Int
        let workoutSharePercent: Int
        let topSessions: Int
        let longestSessionMinutes: Int
        let mostCommonWorkoutType: String?
        let averageDurationMinutes: Double?
        let averageEnergyKcal: Double?
        let averageHeartRate: Double?
        let relatedInsights: [WorkoutInsight]
    }
    
    func phaseDetail(for phase: CyclePhase) -> PhaseDetail? {
        let point = workoutByPhase.first { $0.phase == phase }
        let duration = switch phase {
        case .menstruation: 5
        case .follicular: 9
        case .ovulation: 3
        case .luteal: 11
        }
        let hasWorkouts = (point?.workouts ?? 0) > 0

        return PhaseDetail(
            phase: phase,
            rangeLabel: phase == .follicular ? "T6-T14" : (phase == .ovulation ? "T15-T17" : "T18-T28"),
            phaseDurationDays: duration,
            workouts: point?.workouts ?? 0,
            workoutSharePercent: 0,
            topSessions: point?.topSessions ?? 0,
            longestSessionMinutes: 0,
            mostCommonWorkoutType: nil,
            averageDurationMinutes: hasWorkouts ? point?.averageDurationMinutes : nil,
            averageEnergyKcal: hasWorkouts ? point?.averageEnergyKcal : nil,
            averageHeartRate: hasWorkouts ? point?.averageHeartRate : nil,
            relatedInsights: []
        )
    }
    
    // MARK: - Update Logic

    func update(
        settings: CycleSettings,
        records: [CycleRecord],
        entries: [CycleEntry] = [],
        workouts: [WorkoutEntry],
        metrics: [BodyMetric] = [],
        dailyHealthContexts: [DailyHealthContext] = []
    ) {
        var hasher = Hasher()
        hasher.combine(settings.dataIntegritySignature)
        hasher.combine(records.count)
        for r in records { hasher.combine(r.predictionStateSignature) }
        hasher.combine(workouts.count)
        hasher.combine(metrics.count)
        hasher.combine(dailyHealthContexts.count)
        let inputHash = hasher.finalize()
        guard inputHash != lastUpdateInputHash else {
            PredictionDebug.event(
                "InsightsViewModel.update.skipped",
                metadata: ["reason": "sameInput"],
                logger: PredictionLog.performance
            )
            return
        }
        lastUpdateInputHash = inputHash

        PredictionDebug.measure(
            "InsightsViewModel.update",
            metadata: [
                "records": "\(records.count)",
                "workouts": "\(workouts.count)",
                "metrics": "\(metrics.count)",
            ]
        ) {
            let referenceDate = Calendar.current.startOfDay(for: .now)
            let currentForecastDay = calculator.forecast(
                settings: settings,
                records: records,
                startDate: referenceDate,
                days: 1
            ).first
            let currentPredictedCycle = calculator.predictedCycles(
                settings: settings,
                records: records,
                count: 1
            ).first
            let adaptiveLength = currentForecastDay?.predictedCycleLength
                ?? currentPredictedCycle?.cycleLength
                ?? calculator.effectiveCycleLength(settings: settings, records: records)
            let periodDuration = currentPredictedCycle?.periodDuration
                ?? calculator.effectivePeriodDuration(settings: settings, records: records)
            
            let currentCycleDay = currentForecastDay?.cycleDay
                ?? calculator.cycleDay(
                    from: settings.lastPeriodStartDate,
                    cycleLength: adaptiveLength,
                    referenceDate: referenceDate
                )
            let currentPhase = currentForecastDay?.phase
                ?? calculator.phase(
                    cycleDay: currentCycleDay,
                    periodDuration: periodDuration,
                    cycleLength: adaptiveLength
                )
            
            self.currentPhaseInsight = makeCoachInsight(phase: currentPhase, cycleDay: currentCycleDay)
            self.cycleBlueprint = makeCycleBlueprint(currentPhase: currentPhase)
            self.performanceMetrics = makePerformanceMetrics(phase: currentPhase)
            self.cycleEvents = makeCycleEvents(
                settings: settings,
                records: records,
                currentDay: currentCycleDay,
                cycleLength: adaptiveLength,
                referenceDate: referenceDate
            )
            self.smartRecommendation = makeRecommendation(phase: currentPhase, workouts: workouts)
            self.energyForecast = makeEnergyForecast(
                settings: settings,
                records: records,
                currentCycleDay: currentCycleDay
            )
            self.personalInsights = makePersonalInsights(
                workouts: workouts,
                metrics: metrics,
                cycleLength: adaptiveLength,
                periodDuration: periodDuration,
                dailyHealthContexts: dailyHealthContexts,
                records: records
            )
            logPersonalPatternDiagnostics(
                workouts: workouts,
                metrics: metrics,
                dailyHealthContexts: dailyHealthContexts,
                personalInsights: personalInsights,
                cycleLength: adaptiveLength
            )
            self.weightContextSummary = bodyMetricAnalyzer.summary(from: metrics)
            self.workoutByPhase = calculateWorkoutByPhase(workouts: workouts)
            let (patterns, cycleCount) = computeSymptomPatterns(entries: entries, records: records)
            self.symptomPatterns = patterns
            self.symptomDataCycleCount = cycleCount
            self.mesoBlocks = makeMesoBlocks(
                cycleDay: currentCycleDay,
                cycleLength: adaptiveLength,
                periodDuration: periodDuration
            )
            self.weightChartPoints = makeWeightChartPoints(metrics: metrics, cycleLength: adaptiveLength)
            self.feedbackAccuracy = makeFeedbackAccuracy(workouts: workouts)
            self.predictionAccuracy = computePredictionAccuracy(records: records)
            self.cycleComparison = computeCycleComparison(records: records, entries: entries, workouts: workouts)

            let averageLength = averageCycleLength(from: records) ?? adaptiveLength
            stats = [
                Stat(title: String(localized: "insights.averageLength"), value: "\(averageLength)"),
                Stat(title: String(localized: "insights.workoutsTracked"), value: "\(workouts.count)")
            ]

            PredictionDebug.snapshot(
                source: "InsightsViewModel.update",
                settings: settings,
                records: records,
                referenceDate: referenceDate
            )
        }
    }
    
    private func makeFeedbackAccuracy(workouts: [WorkoutEntry]) -> [FeedbackAccuracy] {
        CyclePhase.allCases.compactMap { phase in
            let phaseWorkouts = workouts.filter { $0.phase == phase && $0.decisionFeedback != nil }
            guard phaseWorkouts.count >= 5 else { return nil }
            let justRightCount = phaseWorkouts.filter { $0.decisionFeedback == .justRight }.count
            return FeedbackAccuracy(phase: phase, totalFeedbacks: phaseWorkouts.count, justRightCount: justRightCount)
        }
    }

    // MARK: - Prediction Accuracy

    private func computePredictionAccuracy(records: [CycleRecord]) -> PredictionAccuracy? {
        let cal = Calendar.current
        let sortedRecords = records
            .filter { !$0.isSeed }
            .sorted { $0.startDate < $1.startDate }

        // Require at least 2 records with a calculatedLength (2 completed cycles)
        let completedCount = sortedRecords.filter { $0.calculatedLength != nil }.count
        guard completedCount >= 2 else { return nil }

        var deviations: [Double] = []
        for i in 1..<sortedRecords.count {
            let previous = sortedRecords[i - 1]
            let current = sortedRecords[i]
            guard let prevLength = previous.calculatedLength else { continue }

            let predictedStart = cal.date(
                byAdding: .day,
                value: prevLength,
                to: cal.startOfDay(for: previous.startDate)
            ) ?? previous.startDate
            let actualStart = cal.startOfDay(for: current.startDate)
            let deviationDays = abs(
                cal.dateComponents([.day], from: predictedStart, to: actualStart).day ?? 0
            )
            deviations.append(Double(deviationDays))
        }

        guard !deviations.isEmpty else { return nil }
        let average = deviations.reduce(0, +) / Double(deviations.count)
        return PredictionAccuracy(averageDeviationDays: average, predictionCount: deviations.count)
    }

    // MARK: - Cycle Comparison

    private func computeCycleComparison(
        records: [CycleRecord],
        entries: [CycleEntry],
        workouts: [WorkoutEntry]
    ) -> CycleComparison? {
        let cal = Calendar.current
        let sorted = records
            .filter { !$0.isSeed }
            .sorted { $0.startDate < $1.startDate }

        // Need at least 3 records: current + 2 completed (= 2 abgeschlossene Zyklen)
        guard sorted.count >= 3 else { return nil }

        func summarize(record: CycleRecord, until endDate: Date?, isCurrentCycle: Bool, label: String) -> CycleSummary {
            let start = cal.startOfDay(for: record.startDate)
            let end = endDate.map { cal.startOfDay(for: $0) } ?? cal.startOfDay(for: .now)

            let cycleEntries = entries.filter { e in
                let d = cal.startOfDay(for: e.date)
                return d >= start && d < end
            }
            let cycleWorkouts = workouts.filter { w in
                let d = cal.startOfDay(for: w.date)
                return d >= start && d < end
            }

            let rpeVals = cycleWorkouts.compactMap { $0.rpe }
            let avgRPE: Double? = rpeVals.isEmpty ? nil : Double(rpeVals.reduce(0, +)) / Double(rpeVals.count)

            let energyVals = cycleEntries.compactMap { $0.energyLevel }
            let avgEnergy: Double? = energyVals.isEmpty ? nil : Double(energyVals.reduce(0, +)) / Double(energyVals.count)

            return CycleSummary(
                label: label,
                startDate: record.startDate,
                length: isCurrentCycle ? nil : record.calculatedLength,
                periodDuration: record.periodDuration,
                workoutCount: cycleWorkouts.count,
                averageRPE: avgRPE,
                averageEnergy: avgEnergy
            )
        }

        let n = sorted.count

        // Current cycle = last record (ongoing)
        let currentSummary = summarize(
            record: sorted[n - 1],
            until: nil,
            isCurrentCycle: true,
            label: String(localized: "insights.comparison.current", defaultValue: "Aktuell")
        )

        // Last completed cycle = n-2, ends at sorted[n-1].startDate
        let lastSummary = summarize(
            record: sorted[n - 2],
            until: sorted[n - 1].startDate,
            isCurrentCycle: false,
            label: String(localized: "insights.comparison.last", defaultValue: "Letzter")
        )

        // All completed cycles (indices 0..<n-1), each ending at next record's startDate
        let completedSummaries: [CycleSummary] = (0..<(n - 1)).map { i in
            summarize(record: sorted[i], until: sorted[i + 1].startDate, isCurrentCycle: false, label: "")
        }

        guard !completedSummaries.isEmpty else { return CycleComparison(current: currentSummary, last: lastSummary, average: nil) }

        let lengths = completedSummaries.compactMap { $0.length }
        let avgLength = lengths.isEmpty ? nil : lengths.reduce(0, +) / lengths.count
        let count = completedSummaries.count
        let avgPeriod = completedSummaries.map { $0.periodDuration }.reduce(0, +) / max(1, count)
        let avgWorkouts = completedSummaries.map { $0.workoutCount }.reduce(0, +) / max(1, count)
        let rpeAll = completedSummaries.compactMap { $0.averageRPE }
        let avgRPEAll: Double? = rpeAll.isEmpty ? nil : rpeAll.reduce(0, +) / Double(rpeAll.count)
        let energyAll = completedSummaries.compactMap { $0.averageEnergy }
        let avgEnergyAll: Double? = energyAll.isEmpty ? nil : energyAll.reduce(0, +) / Double(energyAll.count)

        let avgSummary = CycleSummary(
            label: String(localized: "insights.comparison.average", defaultValue: "Ø"),
            startDate: Date(),
            length: avgLength,
            periodDuration: avgPeriod,
            workoutCount: avgWorkouts,
            averageRPE: avgRPEAll,
            averageEnergy: avgEnergyAll
        )

        return CycleComparison(current: currentSummary, last: lastSummary, average: avgSummary)
    }

    private func calculateWorkoutByPhase(workouts: [WorkoutEntry]) -> [WorkoutPhasePoint] {
        CyclePhase.allCases.map { phase in
            let phaseWorkouts = workouts.filter { $0.phase == phase }
            let rpeValues = phaseWorkouts.compactMap(\.rpe)
            let avgRPE = rpeValues.isEmpty ? nil : Double(rpeValues.reduce(0, +)) / Double(rpeValues.count)
            let kcalValues = phaseWorkouts.compactMap(\.activeEnergyKcal)
            let hrValues = phaseWorkouts.compactMap(\.avgHeartRate)

            return WorkoutPhasePoint(
                phase: phase,
                workouts: phaseWorkouts.count,
                averageDurationMinutes: phaseWorkouts.isEmpty ? 0 : phaseWorkouts.map { $0.durationSeconds / 60 }.reduce(0, +) / Double(phaseWorkouts.count),
                averageEnergyKcal: kcalValues.isEmpty ? nil : kcalValues.reduce(0, +) / Double(kcalValues.count),
                averageHeartRate: hrValues.isEmpty ? nil : hrValues.reduce(0, +) / Double(hrValues.count),
                averageRPE: avgRPE,
                topSessions: phaseWorkouts.filter { ($0.rpe ?? 0) >= 8 || $0.feelRaw == "strong" }.count,
                strongCount: phaseWorkouts.filter { $0.feelRaw == WorkoutFeel.strong.rawValue }.count,
                normalCount: phaseWorkouts.filter { $0.feelRaw == WorkoutFeel.normal.rawValue }.count,
                weakCount: phaseWorkouts.filter { $0.feelRaw == WorkoutFeel.weak.rawValue }.count
            )
        }
    }
    
    // MARK: - Weight Chart Data

    private func makeWeightChartPoints(metrics: [BodyMetric], cycleLength: Int) -> [WeightChartPoint] {
        let windowDays = cycleLength * 2
        guard
            let cutoff = Calendar.current.date(byAdding: .day, value: -windowDays, to: .now),
            !metrics.isEmpty
        else { return [] }

        return bodyMetricAnalyzer.preferredMetricsByDay(from: metrics)
            .filter { $0.date >= cutoff && $0.weight != nil }
            .compactMap { metric -> WeightChartPoint? in
                guard let weight = metric.weight else { return nil }
                return WeightChartPoint(
                    id: metric.id,
                    date: Calendar.current.startOfDay(for: metric.date),
                    weightKg: weight,
                    phase: metric.phase ?? .follicular,
                    isBloated: metric.isBloated
                )
            }
            .sorted { $0.date < $1.date }
    }

    // MARK: - Personal Insights Logic (CLA)

    private func makePersonalInsights(
        workouts: [WorkoutEntry],
        metrics: [BodyMetric],
        cycleLength: Int,
        periodDuration: Int,
        dailyHealthContexts: [DailyHealthContext],
        records: [CycleRecord]
    ) -> [PersonalInsight] {
        var insights: [PersonalInsight] = []

        // Signal 1: RPE Divergence in Luteal Phase
        if let rpeInsight = calculateRPEInsight(workouts: workouts) {
            insights.append(rpeInsight)
        }

        // Signal 2: PR Density in Power Window
        if let prInsight = calculatePRInsight(workouts: workouts, cycleLength: cycleLength) {
            insights.append(prInsight)
        }

        // Signal 3: Feel Consistency
        if let feelInsight = calculateFeelInsight(workouts: workouts) {
            insights.append(feelInsight)
        }

        // Signal 4: Weight Retention Logic
        if let weightInsight = calculateWeightInsight(metrics: metrics) {
            insights.append(weightInsight)
        }

        if let sleepInsight = calculateSleepTrainingInsight(workouts: workouts, dailyHealthContexts: dailyHealthContexts) {
            insights.append(sleepInsight)
        }

        if let loadInsight = calculateDailyLoadInsight(workouts: workouts, dailyHealthContexts: dailyHealthContexts) {
            insights.append(loadInsight)
        }

        if let recoveryInsight = calculateRecoveryPhaseInsight(dailyHealthContexts: dailyHealthContexts) {
            insights.append(recoveryInsight)
        }

        if let recoveryWeightInsight = calculateWeightRecoveryInsight(metrics: metrics, dailyHealthContexts: dailyHealthContexts) {
            insights.append(recoveryWeightInsight)
        }

        // Signal 9: Cycle Length Irregularity
        if let irregularityInsight = calculateCycleIrregularityInsight(records: records) {
            insights.append(irregularityInsight)
        }

        return insights
            .uniquedByTitle()
            .sorted { lhs, rhs in
                if importanceRank(lhs.importance) == importanceRank(rhs.importance) {
                    return lhs.title < rhs.title
                }
                return importanceRank(lhs.importance) < importanceRank(rhs.importance)
            }
    }

    private func logPersonalPatternDiagnostics(
        workouts: [WorkoutEntry],
        metrics: [BodyMetric],
        dailyHealthContexts: [DailyHealthContext],
        personalInsights: [PersonalInsight],
        cycleLength: Int
    ) {
        let appleHealthWorkouts = workouts.filter { $0.healthKitUUID != nil }
        let workoutsWithEffort = workouts.filter { $0.rpe != nil }
        let appleHealthWorkoutsWithEffort = appleHealthWorkouts.filter { $0.rpe != nil }
        let lutealWorkoutsWithEffort = workouts.filter { $0.phase == .luteal && $0.rpe != nil }
        let otherWorkoutsWithEffort = workouts.filter { $0.phase != .luteal && $0.rpe != nil }
        let strongFollicularWorkouts = workouts.filter { $0.phase == .follicular && $0.feelRaw == WorkoutFeel.strong.rawValue }
        let bestleistungTrainings = workouts.filter(\.isPR)
        let bestleistungenImPowerFenster = bestleistungTrainings.filter {
            calculator.isPowerWindow(cycleDay: $0.cycleDay, cycleLength: cycleLength)
        }
        let lutealBloatedMetrics = metrics.filter { $0.phase == .luteal && $0.isBloated }
        let contextsByDay = dailyHealthContextsByDay(dailyHealthContexts)
        let lowRecoveryWorkouts = workouts.filter { workout in
            guard let context = contextsByDay[Calendar.current.startOfDay(for: workout.date)], workout.rpe != nil else {
                return false
            }
            let shortSleep = (context.sleepDurationHours ?? 0) > 0 && (context.sleepDurationHours ?? 0) < 6.5
            let irregularSleep = (context.sleepConsistencyScore ?? 100) < 70
            return shortSleep || irregularSleep
        }
        let steadyRecoveryWorkouts = workouts.filter { workout in
            guard let context = contextsByDay[Calendar.current.startOfDay(for: workout.date)], workout.rpe != nil else {
                return false
            }
            let enoughSleep = (context.sleepDurationHours ?? 0) >= 7
            let steadySleep = (context.sleepConsistencyScore ?? 0) >= 75
            return enoughSleep && steadySleep
        }

        let calendar = Calendar.current
        let stepBaseline = median(of: dailyHealthContexts.compactMap(\.stepCount))
        let energyBaseline = median(of: dailyHealthContexts.compactMap(\.activeEnergyKilocalories))
        let highLoadWorkouts = workouts.filter { workout in
            guard workout.feelRaw != nil,
                  let previousDay = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: workout.date)),
                  let context = contextsByDay[previousDay] else {
                return false
            }

            let stepsHigh = stepBaseline.map { baseline in
                (context.stepCount ?? 0) >= baseline * 1.2
            } ?? false
            let energyHigh = energyBaseline.map { baseline in
                (context.activeEnergyKilocalories ?? 0) >= baseline * 1.15
            } ?? false
            return stepsHigh || energyHigh
        }
        let normalLoadWorkouts = workouts.filter { workout in
            guard workout.feelRaw != nil,
                  let previousDay = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: workout.date)),
                  let context = contextsByDay[previousDay] else {
                return false
            }

            let stepsNormal = stepBaseline.map { baseline in
                (context.stepCount ?? 0) <= baseline * 1.05
            } ?? false
            let energyNormal = energyBaseline.map { baseline in
                (context.activeEnergyKilocalories ?? 0) <= baseline * 1.05
            } ?? false
            return stepsNormal && energyNormal
        }

        let follicularContexts = dailyHealthContexts.filter { $0.phase == .follicular }
        let lutealContexts = dailyHealthContexts.filter { $0.phase == .luteal }
        let bloatedDaysWithContext = metrics.compactMap { metric -> DailyHealthContext? in
            guard metric.isBloated else { return nil }
            return contextsByDay[calendar.startOfDay(for: metric.date)]
        }
        let calmDaysWithContext = metrics.compactMap { metric -> DailyHealthContext? in
            guard metric.isBloated == false else { return nil }
            return contextsByDay[calendar.startOfDay(for: metric.date)]
        }

        PredictionDebug.event(
            "insights.personalPatterns.diagnostics",
            metadata: [
                "persoenlicheMuster": "\(personalInsights.count)",
                "trainingsGesamt": "\(workouts.count)",
                "trainingsMitAnstrengung": "\(workoutsWithEffort.count)",
                "appleHealthTrainings": "\(appleHealthWorkouts.count)",
                "appleHealthMitAnstrengung": "\(appleHealthWorkoutsWithEffort.count)",
                "lutealMitAnstrengung": "\(lutealWorkoutsWithEffort.count)",
                "andereMitAnstrengung": "\(otherWorkoutsWithEffort.count)",
                "starkeFollikelTrainings": "\(strongFollicularWorkouts.count)",
                "bestleistungen": "\(bestleistungTrainings.count)",
                "bestleistungenImPowerFenster": "\(bestleistungenImPowerFenster.count)",
                "lutealVoelegefuehl": "\(lutealBloatedMetrics.count)",
                "schlafSchwacheTrainings": "\(lowRecoveryWorkouts.count)",
                "schlafStabileTrainings": "\(steadyRecoveryWorkouts.count)",
                "hoheAlltagslastTrainings": "\(highLoadWorkouts.count)",
                "normaleAlltagslastTrainings": "\(normalLoadWorkouts.count)",
                "gesundheitstageFollikel": "\(follicularContexts.count)",
                "gesundheitstageLuteal": "\(lutealContexts.count)",
                "voelegefuehlMitGesundheitsdaten": "\(bloatedDaysWithContext.count)",
                "ruhigeTageMitGesundheitsdaten": "\(calmDaysWithContext.count)",
            ],
            logger: PredictionLog.prediction,
            level: personalInsights.isEmpty ? .notice : .info
        )
    }
    
    private func calculateRPEInsight(workouts: [WorkoutEntry]) -> PersonalInsight? {
        let lutealWorkouts = workouts.filter { $0.phase == .luteal && $0.rpe != nil }
        let otherWorkouts = workouts.filter { $0.phase != .luteal && $0.rpe != nil }
        
        guard lutealWorkouts.count >= 3, otherWorkouts.count >= 5 else { return nil }
        
        let avgLutealRPE = Double(lutealWorkouts.compactMap(\.rpe).reduce(0, +)) / Double(lutealWorkouts.count)
        let avgOtherRPE = Double(otherWorkouts.compactMap(\.rpe).reduce(0, +)) / Double(otherWorkouts.count)
        
        let diff = avgLutealRPE - avgOtherRPE
        
        if diff >= 1.0 {
            return PersonalInsight(
                title: String(localized: "insight.personal.rpe.title", defaultValue: "Höhere Anstrengung"),
                message: String(format: String(localized: "insight.personal.rpe.message", defaultValue: "Deine Workouts fühlten sich in der Lutealphase im Schnitt um %.1f Punkte anstrengender an. Das ist hormonell bedingt völlig normal."), diff),
                icon: "gauge.with.dots.needle.67percent",
                color: CyclePhase.luteal.accentColor,
                importance: .high,
                phase: .luteal
            )
        }
        return nil
    }
    
    private func calculatePRInsight(workouts: [WorkoutEntry], cycleLength: Int) -> PersonalInsight? {
        let prWorkouts = workouts.filter { $0.isPR }
        guard prWorkouts.count >= 3 else { return nil }
        
        let powerWindowPRs = prWorkouts.filter { calculator.isPowerWindow(cycleDay: $0.cycleDay, cycleLength: cycleLength) }
        let ratio = Double(powerWindowPRs.count) / Double(prWorkouts.count)
        
        if ratio >= 0.4 {
            return PersonalInsight(
                title: String(localized: "insight.personal.pr.title", defaultValue: "Power-Fenster Match"),
                message: String(format: String(localized: "insight.personal.pr.message", defaultValue: "Du nutzt dein hormonelles Kraft-Fenster ideal. %.0f%% deiner Bestleistungen hast du kurz vor dem Eisprung erreicht."), ratio * 100),
                icon: "trophy.fill",
                color: CyclePhase.ovulation.accentColor,
                importance: .medium,
                phase: .ovulation
            )
        }
        return nil
    }
    
    private func calculateFeelInsight(workouts: [WorkoutEntry]) -> PersonalInsight? {
        let follicularStrong = workouts.filter { $0.phase == .follicular && $0.feelRaw == "strong" }
        guard follicularStrong.count >= 3 else { return nil }
        
        return PersonalInsight(
            title: String(localized: "insight.personal.feel.title", defaultValue: "Follikulärer Flow"),
            message: String(localized: "insight.personal.feel.message", defaultValue: "In der Follikelphase loggst du am häufigsten ein 'starkes' Körpergefühl. Nutze diese Phase für neue Herausforderungen."),
            icon: "bolt.fill",
            color: CyclePhase.follicular.accentColor,
            importance: .medium,
            phase: .follicular
        )
    }
    
    private func calculateWeightInsight(metrics: [BodyMetric]) -> PersonalInsight? {
        let lutealBloated = metrics.filter { ($0.phase == .luteal) && $0.isBloated }
        guard lutealBloated.count >= 2 else { return nil }
        
        return PersonalInsight(
            title: String(localized: "insight.personal.weight.title", defaultValue: "Zyklus-Validierung"),
            message: String(localized: "insight.personal.weight.message", defaultValue: "Dein Gewichtsanstieg und das Völlegefühl korrelieren mit deiner Lutealphase. Das sind meist nur Wassereinlagerungen, kein Fettaufbau."),
            icon: "scalemass.fill",
            color: CyclePhase.luteal.accentColor,
            importance: .high,
            phase: .luteal
        )
    }

    private func calculateSleepTrainingInsight(
        workouts: [WorkoutEntry],
        dailyHealthContexts: [DailyHealthContext]
    ) -> PersonalInsight? {
        let contextsByDay = dailyHealthContextsByDay(dailyHealthContexts)

        let lowRecoveryWorkouts = workouts.filter { workout in
            guard let context = contextsByDay[Calendar.current.startOfDay(for: workout.date)], workout.rpe != nil else {
                return false
            }
            let shortSleep = (context.sleepDurationHours ?? 0) > 0 && (context.sleepDurationHours ?? 0) < 6.5
            let irregularSleep = (context.sleepConsistencyScore ?? 100) < 70
            return shortSleep || irregularSleep
        }

        let wellRecoveredWorkouts = workouts.filter { workout in
            guard let context = contextsByDay[Calendar.current.startOfDay(for: workout.date)], workout.rpe != nil else {
                return false
            }
            let enoughSleep = (context.sleepDurationHours ?? 0) >= 7
            let steadySleep = (context.sleepConsistencyScore ?? 0) >= 75
            return enoughSleep && steadySleep
        }

        guard lowRecoveryWorkouts.count >= 3, wellRecoveredWorkouts.count >= 3 else {
            return nil
        }

        let lowRecoveryAverage = average(
            of: lowRecoveryWorkouts.compactMap { workout in
                workout.rpe.map(Double.init)
            }
        )
        let steadyRecoveryAverage = average(
            of: wellRecoveredWorkouts.compactMap { workout in
                workout.rpe.map(Double.init)
            }
        )
        let difference = lowRecoveryAverage - steadyRecoveryAverage

        guard difference >= 0.8 else {
            return nil
        }

        return PersonalInsight(
            title: String(localized: "insight.personal.sleepTraining.title", defaultValue: "Schlaf beeinflusst dein Training"),
            message: String(
                format: String(
                    localized: "insight.personal.sleepTraining.message",
                    defaultValue: "Nach kurzen oder unregelmäßigen Nächten fühlt sich dein Training im Schnitt um %.1f Punkte anstrengender an als nach erholsamerem Schlaf."
                ),
                difference
            ),
            icon: "bed.double.fill",
            color: .indigo,
            importance: .high,
            phase: nil
        )
    }

    private func calculateDailyLoadInsight(
        workouts: [WorkoutEntry],
        dailyHealthContexts: [DailyHealthContext]
    ) -> PersonalInsight? {
        let calendar = Calendar.current
        let contextsByDay = dailyHealthContextsByDay(dailyHealthContexts)
        let stepBaseline = median(of: dailyHealthContexts.compactMap(\.stepCount))
        let energyBaseline = median(of: dailyHealthContexts.compactMap(\.activeEnergyKilocalories))

        let highLoadWorkouts = workouts.filter { workout in
            guard workout.feelRaw != nil,
                  let previousDay = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: workout.date)),
                  let context = contextsByDay[previousDay] else {
                return false
            }

            let highSteps = stepBaseline.map { baseline in
                baseline >= 4000 && (context.stepCount ?? 0) >= baseline * 1.3
            } ?? false
            let highEnergy = energyBaseline.map { baseline in
                baseline >= 150 && (context.activeEnergyKilocalories ?? 0) >= baseline * 1.25
            } ?? false
            return highSteps || highEnergy
        }

        let normalLoadWorkouts = workouts.filter { workout in
            guard workout.feelRaw != nil,
                  let previousDay = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: workout.date)),
                  let context = contextsByDay[previousDay] else {
                return false
            }

            let stepsNormal = stepBaseline.map { baseline in
                (context.stepCount ?? 0) <= baseline * 1.05
            } ?? false
            let energyNormal = energyBaseline.map { baseline in
                (context.activeEnergyKilocalories ?? 0) <= baseline * 1.05
            } ?? false
            return stepsNormal && energyNormal
        }

        guard highLoadWorkouts.count >= 3, normalLoadWorkouts.count >= 3 else {
            return nil
        }

        let highLoadWeakShare = share(
            count: highLoadWorkouts.filter { $0.feelRaw == WorkoutFeel.weak.rawValue }.count,
            total: highLoadWorkouts.count
        )
        let normalLoadWeakShare = share(
            count: normalLoadWorkouts.filter { $0.feelRaw == WorkoutFeel.weak.rawValue }.count,
            total: normalLoadWorkouts.count
        )

        guard highLoadWeakShare >= normalLoadWeakShare + 0.2 else {
            return nil
        }

        return PersonalInsight(
            title: String(localized: "insight.personal.dailyLoad.title", defaultValue: "Hohe Alltagslast bremst dich"),
            message: String(localized: "insight.personal.dailyLoad.message", defaultValue: "Nach Tagen mit besonders viel Bewegung oder Aktivität fühlst du dich im Training häufiger schwächer. Plane dann eher kontrolliert statt maximal."),
            icon: "figure.walk",
            color: .orange,
            importance: .medium,
            phase: nil
        )
    }

    private func calculateRecoveryPhaseInsight(
        dailyHealthContexts: [DailyHealthContext]
    ) -> PersonalInsight? {
        let follicularContexts = dailyHealthContexts.filter { $0.phase == .follicular }
        let lutealContexts = dailyHealthContexts.filter { $0.phase == .luteal }

        guard follicularContexts.count >= 5, lutealContexts.count >= 5 else {
            return nil
        }

        let follicularVariabilityValues = follicularContexts.compactMap(\.heartRateVariability)
        let lutealVariabilityValues = lutealContexts.compactMap(\.heartRateVariability)
        let follicularRestingHeartRateValues = follicularContexts.compactMap(\.restingHeartRate)
        let lutealRestingHeartRateValues = lutealContexts.compactMap(\.restingHeartRate)
        let follicularTemperatureValues = follicularContexts.compactMap(\.temperatureMeasurementCelsius)
        let lutealTemperatureValues = lutealContexts.compactMap(\.temperatureMeasurementCelsius)

        let follicularVariability = average(of: follicularVariabilityValues)
        let lutealVariability = average(of: lutealVariabilityValues)
        let follicularRestingHeartRate = average(of: follicularRestingHeartRateValues)
        let lutealRestingHeartRate = average(of: lutealRestingHeartRateValues)
        let follicularTemperature = average(of: follicularTemperatureValues)
        let lutealTemperature = average(of: lutealTemperatureValues)

        let temperatureDifference = lutealTemperature - follicularTemperature
        let restingHeartRateDifference = lutealRestingHeartRate - follicularRestingHeartRate
        let variabilityDifference = follicularVariability - lutealVariability

        let hasTemperatureSignal = follicularTemperatureValues.count >= 3 && lutealTemperatureValues.count >= 3 && temperatureDifference >= 0.15
        let hasRestingHeartRateSignal = follicularRestingHeartRateValues.count >= 3 && lutealRestingHeartRateValues.count >= 3 && restingHeartRateDifference >= 2
        let hasVariabilitySignal = follicularVariabilityValues.count >= 3 && lutealVariabilityValues.count >= 3 && variabilityDifference >= 6

        guard hasTemperatureSignal || hasRestingHeartRateSignal || hasVariabilitySignal else {
            return nil
        }

        let message: String
        if hasTemperatureSignal && hasVariabilitySignal {
            message = String(localized: "insight.personal.recoveryPhase.message.temperatureAndVariability", defaultValue: "Deine Lutealphase zeigt deutlich höhere Temperatur und etwas weniger Erholungssignale. Das erklärt, warum sich Belastung in dieser Phase oft anders anfühlt.")
        } else if hasRestingHeartRateSignal {
            message = String(localized: "insight.personal.recoveryPhase.message.restingHeartRate", defaultValue: "In deiner Lutealphase liegt dein Ruhepuls im Schnitt höher. Plane dort eher mit etwas mehr Erholung zwischen intensiven Einheiten.")
        } else {
            message = String(localized: "insight.personal.recoveryPhase.message.general", defaultValue: "Deine Erholungssignale verändern sich über die Phasen. Besonders in der Lutealphase reagiert dein Körper sensibler auf Belastung.")
        }

        return PersonalInsight(
            title: String(localized: "insight.personal.recoveryPhase.title", defaultValue: "Erholung verändert sich mit der Phase"),
            message: message,
            icon: "waveform.path.ecg",
            color: CyclePhase.luteal.accentColor,
            importance: .high,
            phase: .luteal
        )
    }

    private func calculateWeightRecoveryInsight(
        metrics: [BodyMetric],
        dailyHealthContexts: [DailyHealthContext]
    ) -> PersonalInsight? {
        let contextsByDay = dailyHealthContextsByDay(dailyHealthContexts)

        let bloatedDays = metrics.compactMap { metric -> DailyHealthContext? in
            guard metric.isBloated else { return nil }
            return contextsByDay[Calendar.current.startOfDay(for: metric.date)]
        }
        let calmDays = metrics.compactMap { metric -> DailyHealthContext? in
            guard metric.isBloated == false else { return nil }
            return contextsByDay[Calendar.current.startOfDay(for: metric.date)]
        }

        guard bloatedDays.count >= 2, calmDays.count >= 3 else {
            return nil
        }

        let bloatedSleepValues = bloatedDays.compactMap(\.sleepConsistencyScore)
        let calmSleepValues = calmDays.compactMap(\.sleepConsistencyScore)
        let bloatedTemperatureValues = bloatedDays.compactMap(\.temperatureMeasurementCelsius)
        let calmTemperatureValues = calmDays.compactMap(\.temperatureMeasurementCelsius)

        let bloatedSleepConsistency = average(of: bloatedSleepValues)
        let calmSleepConsistency = average(of: calmSleepValues)
        let bloatedTemperature = average(of: bloatedTemperatureValues)
        let calmTemperature = average(of: calmTemperatureValues)

        let sleepDifference = calmSleepConsistency - bloatedSleepConsistency
        let temperatureDifference = bloatedTemperature - calmTemperature

        let hasSleepSignal = bloatedSleepValues.count >= 2 && calmSleepValues.count >= 3 && sleepDifference >= 8
        let hasTemperatureSignal = bloatedTemperatureValues.count >= 2 && calmTemperatureValues.count >= 3 && temperatureDifference >= 0.12

        guard hasSleepSignal || hasTemperatureSignal else {
            return nil
        }

        return PersonalInsight(
            title: String(localized: "insight.personal.weightRecovery.title", defaultValue: "Gewicht braucht Erholungskontext"),
            message: String(localized: "insight.personal.weightRecovery.message", defaultValue: "An Tagen mit Völlegefühl zeigen sich bei dir oft auch veränderte Erholungssignale. Gewicht allein erklärt also nicht alles – Schlaf und Zyklusphase spielen mit hinein."),
            icon: "scalemass.fill",
            color: .teal,
            importance: .medium,
            phase: nil
        )
    }

    private func calculateCycleIrregularityInsight(records: [CycleRecord]) -> PersonalInsight? {
        let realRecords = records
            .filter { !$0.isSeed }
            .sorted { $0.startDate < $1.startDate }

        guard realRecords.count >= 4 else { return nil }

        // Calculate cycle lengths from consecutive real records
        var lengths: [Double] = []
        for i in 1..<realRecords.count {
            let days = Calendar.current.dateComponents(
                [.day],
                from: realRecords[i - 1].startDate,
                to: realRecords[i].startDate
            ).day ?? 0
            if days >= 14 && days <= 60 {
                lengths.append(Double(days))
            }
        }

        guard lengths.count >= 3 else { return nil }

        let mean = lengths.reduce(0, +) / Double(lengths.count)
        let variance = lengths.map { pow($0 - mean, 2) }.reduce(0, +) / Double(lengths.count)
        let stdDev = sqrt(variance)

        guard stdDev >= 5.0 else { return nil }

        let minLen = Int(lengths.min() ?? mean)
        let maxLen = Int(lengths.max() ?? mean)

        return PersonalInsight(
            title: String(localized: "insight.personal.irregularity.title", defaultValue: "Unregelmäßiger Zyklus"),
            message: String(
                format: String(
                    localized: "insight.personal.irregularity.message",
                    defaultValue: "Deine Zykluslängen schwanken zwischen %d und %d Tagen (Streuung ±%.0f Tage). Das macht Vorhersagen weniger präzise — bei dir zählt der aktuelle Zyklustag mehr als der Durchschnittswert."
                ),
                minLen,
                maxLen,
                stdDev
            ),
            icon: "waveform.path.ecg",
            color: .orange,
            importance: .high,
            phase: nil
        )
    }

    private func dailyHealthContextsByDay(_ contexts: [DailyHealthContext]) -> [Date: DailyHealthContext] {
        Dictionary(
            uniqueKeysWithValues: contexts.map { (Calendar.current.startOfDay(for: $0.date), $0) }
        )
    }

    private func average(of values: [Double]) -> Double {
        guard values.isEmpty == false else {
            return 0
        }
        return values.reduce(0, +) / Double(values.count)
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

    private func share(count: Int, total: Int) -> Double {
        guard total > 0 else {
            return 0
        }
        return Double(count) / Double(total)
    }

    private func importanceRank(_ importance: PersonalInsight.Importance) -> Int {
        switch importance {
        case .high:
            return 0
        case .medium:
            return 1
        case .low:
            return 2
        }
    }

    // MARK: - Factory Methods
    
    private func makeCycleBlueprint(currentPhase: CyclePhase) -> [PhaseStructure] {
        // Defines the strategic progression of the cycle
        return [
            PhaseStructure(phase: .menstruation, focusLabel: String(localized: "phase.focus.recover", defaultValue: "Erholen"), isCurrent: currentPhase == .menstruation),
            PhaseStructure(phase: .follicular, focusLabel: String(localized: "phase.focus.build", defaultValue: "Aufbauen"), isCurrent: currentPhase == .follicular),
            PhaseStructure(phase: .ovulation, focusLabel: String(localized: "phase.focus.peak", defaultValue: "Spitze"), isCurrent: currentPhase == .ovulation),
            PhaseStructure(phase: .luteal, focusLabel: String(localized: "phase.focus.sustain", defaultValue: "Halten"), isCurrent: currentPhase == .luteal)
        ]
    }
    
    private func makeEnergyForecast(
        settings: CycleSettings,
        records: [CycleRecord],
        currentCycleDay: Int
    ) -> [EnergyPoint] {
        // Generate points for the entire theoretical cycle (Day 1 to End)
        // This creates a consistent "Cycle Shape" regardless of the actual calendar date
        var points: [EnergyPoint] = []
        let calendar = Calendar.current
        let predictedCycle = calculator.predictedCycles(
            settings: settings,
            records: records,
            count: 1
        ).first
        let cycleLength = predictedCycle?.cycleLength
            ?? calculator.effectiveCycleLength(settings: settings, records: records)
        let periodDuration = predictedCycle?.periodDuration
            ?? calculator.effectivePeriodDuration(settings: settings, records: records)
        let cycleStartDate = predictedCycle?.startDate ?? settings.lastPeriodStartDate
        
        for dayIndex in 1...cycleLength {
            let phase = calculator.phase(cycleDay: dayIndex, periodDuration: periodDuration, cycleLength: cycleLength)
            
            // Calculate date for this cycle day relative to START of cycle
            // This is for display purposes on the chart axis if needed
            let date = calendar.date(byAdding: .day, value: dayIndex - 1, to: cycleStartDate) ?? Date()
            
            points.append(EnergyPoint(
                date: date,
                dayIndex: dayIndex,
                energyScore: phase.energyScore, // 20, 72, 100, 55
                phase: phase,
                isCurrentDay: dayIndex == currentCycleDay
            ))
        }
        return points
    }
    
    private func makeCoachInsight(phase: CyclePhase, cycleDay: Int) -> CoachInsight {
        let title: String
        let message: String
        
        switch phase {
        case .menstruation:
            title = String(localized: "insight.hero.menstruation.title", defaultValue: "Reset & Recharge")
            message = String(localized: "insight.hero.menstruation.message", defaultValue: "Dein Körper nutzt viel Energie für die Erneuerung. Fokus auf Regeneration.")
        case .follicular:
            title = String(localized: "insight.hero.follicular.title", defaultValue: "Energie steigt an")
            message = String(localized: "insight.hero.follicular.message", defaultValue: "Östrogen baut sich auf. Deine Kraft und Ausdauer kehren zurück.")
        case .ovulation:
            title = String(localized: "insight.hero.ovulation.title", defaultValue: "Maximale Power")
            message = String(localized: "insight.hero.ovulation.message", defaultValue: "Du bist in deiner stärksten Phase. Perfekt für PRs und hohe Intensität.")
        case .luteal:
            title = String(localized: "insight.hero.luteal.title", defaultValue: "Körperwahrnehmung")
            message = String(localized: "insight.hero.luteal.message", defaultValue: "Progesteron dominiert. Deine Körpertemperatur steigt, Erholung ist jetzt wichtiger.")
        }
        
        return CoachInsight(title: title, message: message, phase: phase)
    }
    
    private func makePerformanceMetrics(phase: CyclePhase) -> PerformanceMetrics {
        // Values based on biological phase characteristics (normalized 0.0 - 1.0)
        switch phase {
        case .menstruation:
            return PerformanceMetrics(strength: 0.3, endurance: 0.4, recovery: 0.8)
        case .follicular:
            return PerformanceMetrics(strength: 0.8, endurance: 0.9, recovery: 0.6)
        case .ovulation:
            return PerformanceMetrics(strength: 1.0, endurance: 0.8, recovery: 0.5)
        case .luteal:
            return PerformanceMetrics(strength: 0.6, endurance: 0.5, recovery: 0.4)
        }
    }
    
    private func makeCycleEvents(
        settings: CycleSettings,
        records: [CycleRecord],
        currentDay: Int,
        cycleLength: Int,
        referenceDate: Date
    ) -> [CycleEvent] {
        var events: [CycleEvent] = []

        let daysUntilOv = calculator.daysUntilOvulation(
            settings: settings,
            records: records,
            referenceDate: referenceDate
        )
        if let ovulationWindow = calculator.nextOvulationWindow(
            settings: settings,
            records: records,
            referenceDate: referenceDate
        ), daysUntilOv < 14 {
            events.append(CycleEvent(
                title: String(localized: "insight.event.ovulation", defaultValue: "Eisprung"),
                dateLabel: windowLabel(for: ovulationWindow, relativeTo: referenceDate),
                daysUntil: daysUntilOv,
                type: .ovulation,
                isPowerWindow: false
            ))
        }

        let daysUntilPeriod = calculator.daysUntilNextPeriod(
            settings: settings,
            records: records,
            referenceDate: referenceDate
        )
        if let periodWindow = calculator.nextPeriodWindow(
            settings: settings,
            records: records,
            referenceDate: referenceDate
        ) {
            events.append(CycleEvent(
                title: String(localized: "insight.event.period", defaultValue: "Nächste Periode"),
                dateLabel: windowLabel(for: periodWindow, relativeTo: referenceDate),
                daysUntil: daysUntilPeriod,
                type: .period,
                isPowerWindow: false
            ))
        }

        let powerWindowActive = calculator.isPowerWindow(cycleDay: currentDay, cycleLength: cycleLength)
        if powerWindowActive {
            events.append(CycleEvent(
                title: String(localized: "insight.event.power", defaultValue: "Power Fenster"),
                dateLabel: String(localized: "insight.event.active", defaultValue: "Jetzt aktiv"),
                daysUntil: 0,
                type: .powerWindow,
                isPowerWindow: true
            ))
        } else if let ovulationWindow = calculator.nextOvulationWindow(
            settings: settings,
            records: records,
            referenceDate: referenceDate
        ) {
            let powerWindowStart = Calendar.current.date(
                byAdding: .day,
                value: -4,
                to: ovulationWindow.centerDate
            ) ?? ovulationWindow.centerDate
            let daysUntilPowerWindow = max(
                0,
                Calendar.current.dateComponents(
                    [.day],
                    from: Calendar.current.startOfDay(for: referenceDate),
                    to: Calendar.current.startOfDay(for: powerWindowStart)
                ).day ?? 0
            )

            if daysUntilPowerWindow <= 7 {
                events.append(CycleEvent(
                    title: String(localized: "insight.event.power", defaultValue: "Power Fenster"),
                    dateLabel: daysUntilPowerWindow == 0
                        ? String(localized: "insight.event.active", defaultValue: "Jetzt aktiv")
                        : relativeLabel(daysUntil: daysUntilPowerWindow),
                    daysUntil: daysUntilPowerWindow,
                    type: .powerWindow,
                    isPowerWindow: true
                ))
            }
        }
        
        return events.sorted { $0.daysUntil < $1.daysUntil }
    }
    
    private func makeRecommendation(phase: CyclePhase, workouts: [WorkoutEntry]) -> Recommendation {
        // Simple logic first, can be enhanced with workout data later
        switch phase {
        case .menstruation:
            return Recommendation(
                title: String(localized: "insight.rec.rest.title", defaultValue: "Fokus: Mobilität"),
                subtitle: String(localized: "insight.rec.rest.subtitle", defaultValue: "Yoga oder leichtes Spazieren hilft gegen Krämpfe."),
                icon: "figure.mind.and.body",
                type: .activeRecovery
            )
        case .follicular:
             return Recommendation(
                title: String(localized: "insight.rec.build.title", defaultValue: "Fokus: Volumen"),
                subtitle: String(localized: "insight.rec.build.subtitle", defaultValue: "Erhöhe Sätze und Wiederholungen. Dein Körper regeneriert schnell."),
                icon: "dumbbell.fill",
                type: .trainHard
            )
        case .ovulation:
            return Recommendation(
                title: String(localized: "insight.rec.peak.title", defaultValue: "Go Heavy"),
                subtitle: String(localized: "insight.rec.peak.subtitle", defaultValue: "Versuche heute einen PR. Deine Maximalkraft ist am höchsten."),
                icon: "trophy.fill",
                type: .trainHard
            )
        case .luteal:
            return Recommendation(
                title: String(localized: "insight.rec.maintain.title", defaultValue: "Technik & Deload"),
                subtitle: String(localized: "insight.rec.maintain.subtitle", defaultValue: "Behalte Gewichte bei, aber reduziere das Volumen."),
                icon: "figure.flexibility",
                type: .rest // meaning "take it easier"
            )
        }
    }

    // MARK: - Mesozyklus Blocks

    private func makeMesoBlocks(cycleDay: Int, cycleLength: Int, periodDuration: Int) -> [MesoBlock] {
        let ovulationStart = calculator.predictedOvulationDay(for: cycleLength)
        let ovulationEnd = min(cycleLength, ovulationStart + 2)

        let ranges: [(phase: CyclePhase, start: Int, end: Int)] = [
            (.menstruation, 1, periodDuration),
            (.follicular, periodDuration + 1, max(periodDuration + 1, ovulationStart - 1)),
            (.ovulation, ovulationStart, ovulationEnd),
            (.luteal, ovulationEnd + 1, cycleLength),
        ]

        return ranges.enumerated().compactMap { index, item in
            guard item.start <= item.end, item.end <= cycleLength else { return nil }
            return MesoBlock(
                blockNumber: index + 1,
                phase: item.phase,
                focusLabel: mesoFocusLabel(for: item.phase),
                trainingDirective: mesoTrainingDirective(for: item.phase),
                cycleDayStart: item.start,
                cycleDayEnd: item.end,
                isCurrentBlock: cycleDay >= item.start && cycleDay <= item.end
            )
        }
    }

    private func mesoFocusLabel(for phase: CyclePhase) -> String {
        switch phase {
        case .menstruation:
            return String(localized: "meso.focus.menstruation", defaultValue: "Deload")
        case .follicular:
            return String(localized: "meso.focus.follicular", defaultValue: "Aufbau")
        case .ovulation:
            return String(localized: "meso.focus.ovulation", defaultValue: "Peak")
        case .luteal:
            return String(localized: "meso.focus.luteal", defaultValue: "Erhalt")
        }
    }

    private func mesoTrainingDirective(for phase: CyclePhase) -> String {
        switch phase {
        case .menstruation:
            return String(localized: "meso.directive.menstruation", defaultValue: "Mobility, aktive Erholung, kein Ego-Training.")
        case .follicular:
            return String(localized: "meso.directive.follicular", defaultValue: "Volumen und Intensität steigern, Hypertrophie-Fokus.")
        case .ovulation:
            return String(localized: "meso.directive.ovulation", defaultValue: "Maximalkraft, PRs anstreben, neue Gewichte testen.")
        case .luteal:
            return String(localized: "meso.directive.luteal", defaultValue: "Gewichte halten, Volumen reduzieren, Technik-Woche.")
        }
    }

    // MARK: - Symptom Pattern Analysis

    /// Returns detected symptom patterns and the total number of cycles with symptom data.
    private func computeSymptomPatterns(
        entries: [CycleEntry],
        records: [CycleRecord]
    ) -> ([SymptomPattern], Int) {
        let realRecords = records
            .filter { !$0.isSeed }
            .sorted { $0.startDate < $1.startDate }
        guard realRecords.count >= 3 else { return ([], realRecords.count) }

        let calendar = Calendar.current

        // Build cycle date ranges: [cycleStart, nextCycleStart)
        var cycleRanges: [(start: Date, end: Date)] = []
        for i in 0..<realRecords.count {
            let start = calendar.startOfDay(for: realRecords[i].startDate)
            let end: Date
            if i + 1 < realRecords.count {
                end = calendar.startOfDay(for: realRecords[i + 1].startDate)
            } else {
                end = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: .now)) ?? .now
            }
            cycleRanges.append((start, end))
        }

        // For each cycle index, collect list of (symptom, cycleDay) seen in that cycle
        var cycleSymptomDays: [[(Symptom, Int)]] = Array(repeating: [], count: cycleRanges.count)

        for entry in entries where !entry.symptoms.isEmpty {
            let entryDay = calendar.startOfDay(for: entry.date)
            guard let idx = cycleRanges.firstIndex(where: { $0.start <= entryDay && entryDay < $0.end }) else { continue }
            let day = max(1, calendar.dateComponents([.day], from: cycleRanges[idx].start, to: entryDay).day! + 1)
            for symptom in entry.symptoms {
                cycleSymptomDays[idx].append((symptom, day))
            }
        }

        let totalCycles = cycleSymptomDays.filter { !$0.isEmpty }.count
        guard totalCycles >= 3 else { return ([], totalCycles) }

        var patterns: [SymptomPattern] = []

        for symptom in Symptom.allCases {
            // Days per cycle where this symptom appeared
            let daysByCycle: [[Int]] = cycleRanges.indices.compactMap { idx in
                let days = cycleSymptomDays[idx].filter { $0.0 == symptom }.map { $0.1 }
                return days.isEmpty ? nil : days
            }
            guard daysByCycle.count >= 3 else { continue }

            let allDays = daysByCycle.flatMap { $0 }
            let minDay = allDays.min() ?? 1
            let maxDay = allDays.max() ?? 28

            // Slide a 3-day window and find the best fit
            var bestStart = minDay
            var bestCount = 0
            for windowStart in minDay...maxDay {
                let windowEnd = windowStart + 2
                let count = daysByCycle.filter { $0.contains { $0 >= windowStart && $0 <= windowEnd } }.count
                if count > bestCount {
                    bestCount = count
                    bestStart = windowStart
                }
            }

            let frequency = Double(bestCount) / Double(totalCycles)
            guard frequency >= 0.60 else { continue }

            patterns.append(SymptomPattern(
                symptom: symptom,
                peakWindowStart: bestStart,
                peakWindowEnd: bestStart + 2,
                frequency: frequency,
                matchingCycles: bestCount,
                totalCycles: totalCycles
            ))
        }

        return (patterns.sorted { $0.frequency > $1.frequency }, totalCycles)
    }

    // MARK: - Helpers

    private func averageCycleLength(from records: [CycleRecord]) -> Int? {
        let lengths = records
            .filter { $0.source != "seed" }
            .compactMap(\.calculatedLength)
            .filter { (21...45).contains($0) }
        guard !lengths.isEmpty else { return nil }
        return Int(round(Double(lengths.reduce(0, +)) / Double(lengths.count)))
    }

    private func windowLabel(
        for window: CycleCalculator.PredictionWindow,
        relativeTo referenceDate: Date
    ) -> String {
        let calendar = Calendar.current
        let rangeLabel: String

        if calendar.isDate(window.earliestDate, inSameDayAs: window.latestDate) {
            rangeLabel = window.centerDate.formatted(.dateTime.day().month(.abbreviated))
        } else {
            rangeLabel = "\(window.earliestDate.formatted(.dateTime.day().month(.abbreviated)))-\(window.latestDate.formatted(.dateTime.day().month(.abbreviated)))"
        }

        let daysUntil = max(
            0,
            calendar.dateComponents(
                [.day],
                from: calendar.startOfDay(for: referenceDate),
                to: window.centerDate
            ).day ?? 0
        )

        guard daysUntil > 0 else {
            return rangeLabel
        }

        return "\(rangeLabel) | \(relativeLabel(daysUntil: daysUntil))"
    }

    private func relativeLabel(daysUntil: Int) -> String {
        "in \(daysUntil) Tagen"
    }
}

private extension Array where Element == InsightsViewModel.PersonalInsight {
    func uniquedByTitle() -> [Element] {
        var seenTitles = Set<String>()
        return filter { seenTitles.insert($0.title).inserted }
    }
}
