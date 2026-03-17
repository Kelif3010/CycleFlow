import Foundation
import Observation

@MainActor
@Observable
final class InsightsViewModel {
    struct Stat: Identifiable {
        let title: String
        let value: String

        var id: String { title }
    }

    struct EnergyPoint: Identifiable {
        let date: Date
        let energyScore: Int
        let phase: CyclePhase

        var id: Date { date }
    }

    struct WorkoutPhasePoint: Identifiable {
        let phase: CyclePhase
        let workouts: Int
        let personalRecords: Int
        let averageDurationMinutes: Double
        let averageEnergyKcal: Double?
        let averageHeartRate: Double?
        let averageExertion: Double?
        let topSessions: Int

        var id: CyclePhase { phase }
    }

    struct WorkoutPhaseDetail: Identifiable {
        let phase: CyclePhase
        let rangeLabel: String
        let phaseDurationDays: Int
        let workouts: Int
        let personalRecords: Int
        let workoutSharePercent: Double
        let averageDurationMinutes: Double?
        let averageEnergyKcal: Double?
        let averageHeartRate: Double?
        let averageExertion: Double?
        let topSessions: Int
        let longestSessionMinutes: Double?
        let mostCommonWorkoutType: String?
        let durationDeltaPercent: Double?
        let energyDeltaPercent: Double?
        let heartRateDelta: Double?
        let exertionDelta: Double?
        let relatedInsights: [WorkoutInsight]

        var id: CyclePhase { phase }
    }

    struct PersonalRecordPhasePoint: Identifiable {
        let phase: CyclePhase
        let records: Int

        var id: CyclePhase { phase }
    }

    struct PersonalRecordExercise: Identifiable {
        let name: String
        let records: Int
        let latestDate: Date
        let latestPhase: CyclePhase
        let bestLiftSummary: String?

        var id: String { name.lowercased() }
    }

    struct PersonalRecordPrediction: Identifiable {
        let targetDate: Date
        let targetPhase: CyclePhase
        let summary: String
        let rationale: String

        var id: String { "\(targetPhase.rawValue)-\(targetDate.timeIntervalSince1970)" }
    }

    struct WorkoutInsight: Identifiable {
        let title: String
        let message: String
        let phase: CyclePhase?

        var id: String { "\(title)-\(message)" }
    }

    struct CycleHistoryPoint: Identifiable {
        let label: String
        let length: Int

        var id: String { label }
    }

    struct WeightTrendPoint: Identifiable {
        let date: Date
        let rawWeightKg: Double
        let normalizedWeightKg: Double
        let phase: CyclePhase

        var id: Date { date }
    }

    struct WeightInsight: Identifiable {
        let title: String
        let message: String

        var id: String { "\(title)-\(message)" }
    }

    struct WeightSummary {
        let latestRawWeightKg: Double
        let latestNormalizedWeightKg: Double
        let latestPhase: CyclePhase
    }

    private let calculator = CycleCalculator()

    var stats: [Stat] = []
    var upcomingDays: [CycleCalculator.ForecastDay] = []
    var energyCurve: [EnergyPoint] = []
    var workoutByPhase: [WorkoutPhasePoint] = []
    var workoutInsights: [WorkoutInsight] = []
    var workoutPhaseDetails: [CyclePhase: WorkoutPhaseDetail] = [:]
    var cycleHistory: [CycleHistoryPoint] = []
    var strongestWorkoutPhase: CyclePhase?
    var personalRecordByPhase: [PersonalRecordPhasePoint] = []
    var personalRecordHighlights: [PersonalRecordExercise] = []
    var personalRecordPrediction: PersonalRecordPrediction?
    var strongestPRPhase: CyclePhase?
    var weightTrend: [WeightTrendPoint] = []
    var weightInsights: [WeightInsight] = []
    var weightSummary: WeightSummary?

    func update(settings: CycleSettings, records: [CycleRecord], workouts: [WorkoutEntry], weights: [WeightEntry]) {
        let adaptiveLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let averageLength = averageCycleLength(from: records) ?? adaptiveLength
        let confidence = calculator.confidence(from: records)
        let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)

        energyCurve = calculator.forecast(
            settings: settings,
            cycleLength: adaptiveLength,
            periodDuration: periodDuration,
            days: 30
        )
        .map { day in
            EnergyPoint(date: day.date, energyScore: day.energyScore, phase: day.phase)
        }

        let phaseMap: [UUID: CyclePhase] = Dictionary(uniqueKeysWithValues: workouts.map { workout in
            let day = calculator.cycleDay(
                from: settings.lastPeriodStartDate,
                cycleLength: adaptiveLength,
                referenceDate: workout.date
            )
            let phase = calculator.phase(cycleDay: day, periodDuration: periodDuration, cycleLength: adaptiveLength)
            return (workout.id, phase)
        })

        let personalRecordWorkouts = workouts.filter(\.isPersonalRecord)

        workoutByPhase = makeWorkoutPhasePoints(
            from: workouts,
            personalRecordWorkouts: personalRecordWorkouts,
            phaseMap: phaseMap
        )
        workoutInsights = makeWorkoutInsights(from: workoutByPhase, workouts: workouts)
        personalRecordByPhase = makePersonalRecordPhasePoints(
            from: personalRecordWorkouts,
            phaseMap: phaseMap
        )
        personalRecordHighlights = makePersonalRecordHighlights(
            from: personalRecordWorkouts,
            phaseMap: phaseMap
        )
        strongestPRPhase = preferredPersonalRecordPhase(from: personalRecordByPhase)
        personalRecordPrediction = makePersonalRecordPrediction(
            settings: settings,
            personalRecordPoints: personalRecordByPhase,
            cycleLength: adaptiveLength,
            periodDuration: periodDuration
        )
        workoutPhaseDetails = makeWorkoutPhaseDetails(
            from: workouts,
            points: workoutByPhase,
            insights: workoutInsights,
            cycleLength: adaptiveLength,
            periodDuration: periodDuration,
            phaseMap: phaseMap
        )
        cycleHistory = makeCycleHistoryPoints(from: records)
        strongestWorkoutPhase = strongestPhase(from: workoutByPhase)
        weightTrend = makeWeightTrend(from: weights)
        weightInsights = makeWeightInsights(from: weightTrend)
        weightSummary = makeWeightSummary(from: weightTrend)

        stats = [
            Stat(
                title: String(localized: "insights.cyclesTracked"),
                value: "\(records.filter { $0.source != "seed" }.count)"
            ),
            Stat(
                title: String(localized: "insights.averageLength"),
                value: "\(averageLength)"
            ),
            Stat(
                title: String(localized: "insights.forecastConfidence"),
                value: confidence.localizedDescription
            ),
            Stat(
                title: String(localized: "insights.workoutsTracked"),
                value: "\(workouts.count)"
            ),
        ]

        upcomingDays = Array(
            calculator.forecast(
                settings: settings,
                cycleLength: adaptiveLength,
                periodDuration: periodDuration,
                days: 7
            )
        )
    }

    private func makeWeightTrend(from weights: [WeightEntry]) -> [WeightTrendPoint] {
        guard weights.isEmpty == false else {
            return []
        }

        let sortedWeights = weights.sorted { $0.date < $1.date }
        let overallAverage = averageValue(for: sortedWeights.map(\.weightKg)) ?? 0
        let phaseAverages = Dictionary(grouping: sortedWeights, by: \.phase).mapValues { phaseWeights in
            averageValue(for: phaseWeights.map(\.weightKg)) ?? overallAverage
        }

        return sortedWeights.map { entry in
            let phaseAverage = phaseAverages[entry.phase] ?? overallAverage
            let normalizedWeight = entry.weightKg - (phaseAverage - overallAverage)

            return WeightTrendPoint(
                date: entry.date,
                rawWeightKg: entry.weightKg,
                normalizedWeightKg: normalizedWeight,
                phase: entry.phase
            )
        }
    }

    private func makeWeightInsights(from points: [WeightTrendPoint]) -> [WeightInsight] {
        guard points.count >= 3 else {
            return []
        }

        let grouped = Dictionary(grouping: points, by: \.phase)
        var insights: [WeightInsight] = []

        if let lutealAverage = grouped[.luteal].flatMap({ averageValue(for: $0.map(\.rawWeightKg)) }),
           let follicularAverage = grouped[.follicular].flatMap({ averageValue(for: $0.map(\.rawWeightKg)) }) {
            let delta = lutealAverage - follicularAverage
            if delta >= 0.6 {
                let message = String(
                    format: String(localized: "insights.weightInsightRetention"),
                    locale: .current,
                    delta
                )
                insights.append(
                    WeightInsight(
                        title: String(localized: "insights.weightInsightRetentionTitle"),
                        message: message
                    )
                )
            }
        }

        if let latest = points.last {
            let delta = latest.rawWeightKg - latest.normalizedWeightKg
            if abs(delta) >= 0.5 {
                let message = String(
                    format: String(localized: "insights.weightInsightNormalized"),
                    locale: .current,
                    abs(delta),
                    latest.phase.localizedName
                )
                insights.append(
                    WeightInsight(
                        title: String(localized: "insights.weightInsightNormalizedTitle"),
                        message: message
                    )
                )
            }
        }

        return Array(insights.prefix(3))
    }

    private func makeWeightSummary(from points: [WeightTrendPoint]) -> WeightSummary? {
        guard let latest = points.last else {
            return nil
        }

        return WeightSummary(
            latestRawWeightKg: latest.rawWeightKg,
            latestNormalizedWeightKg: latest.normalizedWeightKg,
            latestPhase: latest.phase
        )
    }

    func phaseDetail(for phase: CyclePhase) -> WorkoutPhaseDetail? {
        workoutPhaseDetails[phase]
    }

    private func averageCycleLength(from records: [CycleRecord]) -> Int? {
        let lengths = records
            .filter { $0.source != "seed" }
            .compactMap(\.calculatedLength)
            .filter { (21...45).contains($0) }
        guard !lengths.isEmpty else {
            return nil
        }
        return Int(round(Double(lengths.reduce(0, +)) / Double(lengths.count)))
    }

    private func makeWorkoutPhasePoints(
        from workouts: [WorkoutEntry],
        personalRecordWorkouts: [WorkoutEntry],
        phaseMap: [UUID: CyclePhase]
    ) -> [WorkoutPhasePoint] {
        let topWorkoutIDs = topWorkoutIDs(from: workouts)
        let personalRecordIDs = Set(personalRecordWorkouts.map(\.id))

        return CyclePhase.allCases.map { phase in
            let phaseWorkouts = workouts.filter { phaseMap[$0.id] == phase }
            let averageDurationMinutes = averageValue(for: phaseWorkouts.map { $0.durationSeconds / 60 }) ?? 0
            let averageEnergyKcal = averageValue(for: phaseWorkouts.compactMap(\.activeEnergyKcal))
            let averageHeartRate = averageValue(for: phaseWorkouts.compactMap(\.avgHeartRate))
            let averageExertion = averageValue(for: phaseWorkouts.compactMap { workout in
                workout.perceivedExertion.map(Double.init)
            })
            let topSessions = phaseWorkouts.filter { topWorkoutIDs.contains($0.id) }.count
            let personalRecords = phaseWorkouts.filter { personalRecordIDs.contains($0.id) }.count

            return WorkoutPhasePoint(
                phase: phase,
                workouts: phaseWorkouts.count,
                personalRecords: personalRecords,
                averageDurationMinutes: averageDurationMinutes,
                averageEnergyKcal: averageEnergyKcal,
                averageHeartRate: averageHeartRate,
                averageExertion: averageExertion,
                topSessions: topSessions
            )
        }
    }

    private func strongestPhase(from points: [WorkoutPhasePoint]) -> CyclePhase? {
        points
            .filter { $0.workouts > 0 }
            .max { lhs, rhs in
                if lhs.topSessions != rhs.topSessions {
                    return lhs.topSessions < rhs.topSessions
                }
                if (lhs.averageEnergyKcal ?? 0) != (rhs.averageEnergyKcal ?? 0) {
                    return (lhs.averageEnergyKcal ?? 0) < (rhs.averageEnergyKcal ?? 0)
                }
                return lhs.averageDurationMinutes < rhs.averageDurationMinutes
            }?
            .phase
    }

    private func makeWorkoutInsights(from points: [WorkoutPhasePoint], workouts: [WorkoutEntry]) -> [WorkoutInsight] {
        guard !workouts.isEmpty else {
            return []
        }

        let trackedPoints = points.filter { $0.workouts > 0 }
        guard !trackedPoints.isEmpty else {
            return []
        }

        var insights: [WorkoutInsight] = []
        let overallDuration = averageValue(for: workouts.map { $0.durationSeconds / 60 })
        let overallEnergy = averageValue(for: workouts.compactMap(\.activeEnergyKcal))
        let overallHeartRate = averageValue(for: workouts.compactMap(\.avgHeartRate))
        let totalTopSessions = trackedPoints.reduce(0) { $0 + $1.topSessions }

        if totalTopSessions >= 3,
           let peakPhase = trackedPoints.max(by: { $0.topSessions < $1.topSessions }),
           peakPhase.topSessions >= 2 {
            let body = String(
                format: String(localized: "insights.workoutInsightPeakBody"),
                locale: .current,
                peakPhase.topSessions,
                totalTopSessions,
                peakPhase.phase.localizedName
            )
            insights.append(
                WorkoutInsight(
                    title: String(localized: "insights.workoutInsightPeakTitle"),
                    message: body,
                    phase: peakPhase.phase
                )
            )
        }

        if let overallEnergy,
           overallEnergy > 0,
           let energeticPhase = trackedPoints.max(by: { ($0.averageEnergyKcal ?? 0) < ($1.averageEnergyKcal ?? 0) }),
           let peakEnergy = energeticPhase.averageEnergyKcal {
            let percentDelta = ((peakEnergy - overallEnergy) / overallEnergy) * 100
            if percentDelta >= 12 {
                let body = String(
                    format: String(localized: "insights.workoutInsightEnergyBody"),
                    locale: .current,
                    energeticPhase.phase.localizedName,
                    percentDelta
                )
                insights.append(
                    WorkoutInsight(
                        title: String(localized: "insights.workoutInsightEnergyTitle"),
                        message: body,
                        phase: energeticPhase.phase
                    )
                )
            }
        }

        if let overallHeartRate,
           let highestHeartRatePhase = trackedPoints.max(by: { ($0.averageHeartRate ?? 0) < ($1.averageHeartRate ?? 0) }),
           let peakHeartRate = highestHeartRatePhase.averageHeartRate {
            let delta = peakHeartRate - overallHeartRate
            if delta >= 3 {
                let body = String(
                    format: String(localized: "insights.workoutInsightHeartRateBody"),
                    locale: .current,
                    delta,
                    highestHeartRatePhase.phase.localizedName
                )
                insights.append(
                    WorkoutInsight(
                        title: String(localized: "insights.workoutInsightHeartRateTitle"),
                        message: body,
                        phase: highestHeartRatePhase.phase
                    )
                )
            }
        }

        if let overallDuration,
           overallDuration > 0,
           let menstruationPoint = trackedPoints.first(where: { $0.phase == .menstruation }) {
            let percentDelta = ((menstruationPoint.averageDurationMinutes - overallDuration) / overallDuration) * 100
            if percentDelta <= -10 {
                let body = String(
                    format: String(localized: "insights.workoutInsightDurationShorterBody"),
                    locale: .current,
                    menstruationPoint.phase.localizedName,
                    abs(percentDelta)
                )
                insights.append(
                    WorkoutInsight(
                        title: String(localized: "insights.workoutInsightDurationShorterTitle"),
                        message: body,
                        phase: menstruationPoint.phase
                    )
                )
            } else if percentDelta >= 10 {
                let body = String(
                    format: String(localized: "insights.workoutInsightDurationLongerBody"),
                    locale: .current,
                    menstruationPoint.phase.localizedName,
                    percentDelta
                )
                insights.append(
                    WorkoutInsight(
                        title: String(localized: "insights.workoutInsightDurationLongerTitle"),
                        message: body,
                        phase: menstruationPoint.phase
                    )
                )
            }
        }

        return Array(insights.prefix(4))
    }

    private func makeCycleHistoryPoints(from records: [CycleRecord]) -> [CycleHistoryPoint] {
        let lengths = records
            .filter { $0.source != "seed" }
            .sorted { $0.startDate < $1.startDate }
            .compactMap(\.calculatedLength)
            .filter { (21...45).contains($0) }
            .suffix(12)
            .enumerated()

        return lengths.map { item in
            CycleHistoryPoint(label: "\(item.offset + 1)", length: item.element)
        }
    }

    private func makePersonalRecordPhasePoints(
        from personalRecordWorkouts: [WorkoutEntry],
        phaseMap: [UUID: CyclePhase]
    ) -> [PersonalRecordPhasePoint] {
        CyclePhase.allCases.map { phase in
            PersonalRecordPhasePoint(
                phase: phase,
                records: personalRecordWorkouts.filter { phaseMap[$0.id] == phase }.count
            )
        }
    }

    private func preferredPersonalRecordPhase(from points: [PersonalRecordPhasePoint]) -> CyclePhase? {
        points
            .filter { $0.records > 0 }
            .sorted { lhs, rhs in
                if lhs.records != rhs.records {
                    return lhs.records > rhs.records
                }
                return phasePriority(lhs.phase) < phasePriority(rhs.phase)
            }
            .first?
            .phase
    }

    private func makePersonalRecordHighlights(
        from personalRecordWorkouts: [WorkoutEntry],
        phaseMap: [UUID: CyclePhase]
    ) -> [PersonalRecordExercise] {
        let grouped = Dictionary(grouping: personalRecordWorkouts) { workout in
            normalizedExerciseName(for: workout)
        }

        return grouped.compactMap { name, workouts -> PersonalRecordExercise? in
            guard let latestWorkout = workouts.max(by: { $0.date < $1.date }) else {
                return nil
            }

            let phase = phaseMap[latestWorkout.id] ?? latestWorkout.phase

            return PersonalRecordExercise(
                name: name,
                records: workouts.count,
                latestDate: latestWorkout.date,
                latestPhase: phase,
                bestLiftSummary: bestLiftSummary(from: workouts)
            )
        }
        .sorted { lhs, rhs in
            if lhs.records != rhs.records {
                return lhs.records > rhs.records
            }
            return lhs.latestDate > rhs.latestDate
        }
        .prefix(4)
        .map { $0 }
    }

    private func makePersonalRecordPrediction(
        settings: CycleSettings,
        personalRecordPoints: [PersonalRecordPhasePoint],
        cycleLength: Int,
        periodDuration: Int
    ) -> PersonalRecordPrediction? {
        let totalRecords = personalRecordPoints.reduce(0) { $0 + $1.records }
        guard totalRecords > 0 else {
            return nil
        }

        let preferredPhases = personalRecordPoints
            .filter { $0.records > 0 }
            .sorted { lhs, rhs in
                if lhs.records != rhs.records {
                    return lhs.records > rhs.records
                }
                return phasePriority(lhs.phase) < phasePriority(rhs.phase)
            }

        guard let strongest = preferredPhases.first else {
            return nil
        }

        let forecast = calculator.forecast(
            settings: settings,
            cycleLength: cycleLength,
            periodDuration: periodDuration,
            days: 14
        )

        let phaseOrder = preferredPhases.map(\.phase)
        guard let targetDay = forecast.first(where: { phaseOrder.contains($0.phase) }) else {
            return nil
        }

        let calendar = Calendar.current
        let daysAway = max(
            0,
            calendar.dateComponents(
                [.day],
                from: calendar.startOfDay(for: Date()),
                to: calendar.startOfDay(for: targetDay.date)
            ).day ?? 0
        )
        let formattedDate = targetDay.date.formatted(.dateTime.weekday(.wide).day().month(.wide))

        return PersonalRecordPrediction(
            targetDate: targetDay.date,
            targetPhase: targetDay.phase,
            summary: String(
                format: String(localized: "insights.prPrediction.summary"),
                locale: .current,
                strongest.records,
                totalRecords,
                strongest.phase.localizedName
            ),
            rationale: String(
                format: String(localized: "insights.prPrediction.rationale"),
                locale: .current,
                targetDay.phase.localizedName,
                formattedDate,
                daysAway
            )
        )
    }

    private func makeWorkoutPhaseDetails(
        from workouts: [WorkoutEntry],
        points: [WorkoutPhasePoint],
        insights: [WorkoutInsight],
        cycleLength: Int,
        periodDuration: Int,
        phaseMap: [UUID: CyclePhase]
    ) -> [CyclePhase: WorkoutPhaseDetail] {
        let overallDuration = averageValue(for: workouts.map { $0.durationSeconds / 60 })
        let overallEnergy = averageValue(for: workouts.compactMap(\.activeEnergyKcal))
        let overallHeartRate = averageValue(for: workouts.compactMap(\.avgHeartRate))
        let overallExertion = averageValue(for: workouts.compactMap { workout in
            workout.perceivedExertion.map(Double.init)
        })
        let phaseRanges = phaseRanges(cycleLength: cycleLength, periodDuration: periodDuration)
        let phasePoints = Dictionary(uniqueKeysWithValues: points.map { ($0.phase, $0) })

        return Dictionary(uniqueKeysWithValues: CyclePhase.allCases.map { phase in
            let phaseWorkouts = workouts.filter { phaseMap[$0.id] == phase }
            let point = phasePoints[phase]
            let averageDuration = phaseWorkouts.isEmpty ? nil : point?.averageDurationMinutes
            let averageEnergy = point?.averageEnergyKcal
            let averageHeartRate = point?.averageHeartRate
            let longestSessionMinutes = phaseWorkouts.map { $0.durationSeconds / 60 }.max()
            let workoutSharePercent = workouts.isEmpty
                ? 0
                : (Double(phaseWorkouts.count) / Double(workouts.count)) * 100
            let relatedInsights = insights.filter { $0.phase == phase }

            return (
                phase,
                WorkoutPhaseDetail(
                    phase: phase,
                    rangeLabel: phaseRangeLabel(for: phase, using: phaseRanges),
                    phaseDurationDays: phaseRanges[phase]?.count ?? 0,
                    workouts: phaseWorkouts.count,
                    personalRecords: point?.personalRecords ?? 0,
                    workoutSharePercent: workoutSharePercent,
                    averageDurationMinutes: averageDuration,
                    averageEnergyKcal: averageEnergy,
                    averageHeartRate: averageHeartRate,
                    averageExertion: point?.averageExertion,
                    topSessions: point?.topSessions ?? 0,
                    longestSessionMinutes: longestSessionMinutes,
                    mostCommonWorkoutType: mostCommonWorkoutType(from: phaseWorkouts),
                    durationDeltaPercent: deltaPercent(current: averageDuration, baseline: overallDuration),
                    energyDeltaPercent: deltaPercent(current: averageEnergy, baseline: overallEnergy),
                    heartRateDelta: deltaValue(current: averageHeartRate, baseline: overallHeartRate),
                    exertionDelta: deltaValue(current: point?.averageExertion, baseline: overallExertion),
                    relatedInsights: relatedInsights
                )
            )
        })
    }

    private func topWorkoutIDs(from workouts: [WorkoutEntry]) -> Set<UUID> {
        guard workouts.count >= 4 else {
            return []
        }

        let scoredWorkouts = workouts.map { workout in
            let durationComponent = workout.durationSeconds / 60
            let energyComponent = workout.activeEnergyKcal ?? (durationComponent * 8)
            let heartRateComponent = workout.avgHeartRate ?? 0
            let score = energyComponent + (durationComponent * 3) + (heartRateComponent * 0.5)
            return (id: workout.id, score: score)
        }

        let topCount = min(scoredWorkouts.count, max(3, Int(ceil(Double(scoredWorkouts.count) * 0.25))))
        return Set(scoredWorkouts.sorted(by: { $0.score > $1.score }).prefix(topCount).map(\.id))
    }

    private func phaseRanges(cycleLength: Int, periodDuration: Int) -> [CyclePhase: [Int]] {
        var grouped: [CyclePhase: [Int]] = [:]

        for day in 1...cycleLength {
            let phase = calculator.phase(
                cycleDay: day,
                periodDuration: periodDuration,
                cycleLength: cycleLength
            )
            grouped[phase, default: []].append(day)
        }

        return grouped
    }

    private func phaseRangeLabel(for phase: CyclePhase, using ranges: [CyclePhase: [Int]]) -> String {
        guard let range = ranges[phase], let first = range.first, let last = range.last else {
            return "T-"
        }

        if first == last {
            return "T\(first)"
        }

        return "T\(first)-\(last)"
    }

    private func mostCommonWorkoutType(from workouts: [WorkoutEntry]) -> String? {
        let normalized = workouts.compactMap { workout -> String? in
            let trimmed = workout.workoutType.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }

        guard normalized.isEmpty == false else {
            return nil
        }

        let counts = Dictionary(grouping: normalized, by: { $0 }).mapValues(\.count)
        return counts.max { lhs, rhs in
            if lhs.value != rhs.value {
                return lhs.value < rhs.value
            }
            return lhs.key.localizedCaseInsensitiveCompare(rhs.key) == .orderedDescending
        }?.key
    }

    private func normalizedExerciseName(for workout: WorkoutEntry) -> String {
        let trimmedExerciseName = workout.exerciseName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if trimmedExerciseName.isEmpty == false {
            return trimmedExerciseName
        }

        let trimmedWorkoutType = workout.workoutType.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedWorkoutType.isEmpty == false {
            return trimmedWorkoutType
        }

        return workout.workoutKind.localizedName
    }

    private func bestLiftSummary(from workouts: [WorkoutEntry]) -> String? {
        let weighted = workouts.filter { $0.weightKg != nil }
        guard let bestWorkout = weighted.max(by: { lhs, rhs in
            let lhsScore = (lhs.weightKg ?? 0) * Double(max(lhs.repetitions ?? 1, 1))
            let rhsScore = (rhs.weightKg ?? 0) * Double(max(rhs.repetitions ?? 1, 1))
            return lhsScore < rhsScore
        }) else {
            return nil
        }

        guard let weight = bestWorkout.weightKg else {
            return nil
        }

        let weightLabel = weight.formatted(
            .number.precision(weight.rounded() == weight ? .fractionLength(0) : .fractionLength(1))
        )

        if let repetitions = bestWorkout.repetitions {
            return String(
                format: String(localized: "insights.prHistory.bestLiftValue"),
                locale: .current,
                weightLabel,
                repetitions
            )
        }

        return String(
            format: String(localized: "insights.prHistory.bestLiftWeightOnly"),
            locale: .current,
            weightLabel
        )
    }

    private func phasePriority(_ phase: CyclePhase) -> Int {
        switch phase {
        case .ovulation:
            0
        case .follicular:
            1
        case .luteal:
            2
        case .menstruation:
            3
        }
    }

    private func deltaPercent(current: Double?, baseline: Double?) -> Double? {
        guard let current, let baseline, baseline > 0 else {
            return nil
        }
        return ((current - baseline) / baseline) * 100
    }

    private func deltaValue(current: Double?, baseline: Double?) -> Double? {
        guard let current, let baseline else {
            return nil
        }
        return current - baseline
    }

    private func averageValue(for values: [Double]) -> Double? {
        guard !values.isEmpty else {
            return nil
        }
        return values.reduce(0, +) / Double(values.count)
    }
}
