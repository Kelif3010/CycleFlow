import Foundation

struct CycleCalculator {
    private let fallbackCycleLength = 29
    private let fallbackPeriodDuration = 5
    private let validCycleLengthRange = 21...45
    private let validPeriodDurationRange = 1...14
    private let ovulationWindowLength = 3
    private let recentCycleLimit = 4
    private let futureCycleMeanReversion = 0.82
    private let predictionCycleSafetyBuffer = 2

    struct PredictionWindow: Equatable {
        let centerDate: Date
        let earliestDate: Date
        let latestDate: Date
        let halfWidthDays: Int
        let confidence: ConfidenceLevel
        let horizonIndex: Int

        nonisolated func contains(_ date: Date, calendar: Calendar = .current) -> Bool {
            let normalizedDate = calendar.startOfDay(for: date)
            let normalizedEarliest = calendar.startOfDay(for: earliestDate)
            let normalizedLatest = calendar.startOfDay(for: latestDate)
            return normalizedDate >= normalizedEarliest && normalizedDate <= normalizedLatest
        }
    }

    struct PredictedCycle: Identifiable {
        let cycleIndex: Int
        let startDate: Date
        let cycleLength: Int
        let periodDuration: Int
        let periodWindow: PredictionWindow
        let ovulationWindow: PredictionWindow
        let confidence: ConfidenceLevel

        nonisolated var id: String {
            "\(cycleIndex)-\(startDate.timeIntervalSinceReferenceDate)"
        }
    }

    private struct PredictionModel {
        let baseCycleLength: Int
        let currentCycleLength: Int
        let periodDuration: Int
        let variability: Double
        let confidence: ConfidenceLevel
    }

    nonisolated func effectiveCycleLength(settings: CycleSettings, records: [CycleRecord]) -> Int {
        PredictionDebug.measure("CycleCalculator.effectiveCycleLength") {
            let validatedManualCycleLength = validatedCycleLength(settings.manualCycleLength)
            let observedCycleLength = adaptiveCycleLengthValue(from: records)

            return switch settings.calculationMode {
            case .automatic:
                observedCycleLength ?? validatedManualCycleLength ?? fallbackCycleLength
            case .manual:
                validatedManualCycleLength ?? observedCycleLength ?? fallbackCycleLength
            }
        }
    }

    nonisolated func effectivePeriodDuration(settings: CycleSettings, records: [CycleRecord]) -> Int {
        PredictionDebug.measure("CycleCalculator.effectivePeriodDuration") {
            let validatedManualPeriodDuration = validatedPeriodDuration(settings.manualPeriodDuration)
            let observedPeriodDuration = adaptivePeriodDuration(from: records)
            let recordPeriodDuration = validatedPeriodDuration(records.first?.periodDuration)

            return switch settings.calculationMode {
            case .automatic:
                observedPeriodDuration
                    ?? validatedManualPeriodDuration
                    ?? recordPeriodDuration
                    ?? fallbackPeriodDuration
            case .manual:
                validatedManualPeriodDuration
                    ?? observedPeriodDuration
                    ?? recordPeriodDuration
                    ?? fallbackPeriodDuration
            }
        }
    }

    nonisolated func cycleDay(from lastPeriodStart: Date, cycleLength: Int, referenceDate: Date = .now) -> Int {
        let safeCycleLength = validatedCycleLength(cycleLength) ?? fallbackCycleLength
        let calendar = Calendar.current
        let normalizedToday = calendar.startOfDay(for: .now)
        let normalizedReferenceDate = calendar.startOfDay(for: referenceDate)
        let normalizedLastPeriodStart = calendar.startOfDay(for: lastPeriodStart)

        if normalizedLastPeriodStart > normalizedToday {
            let clampedStartDate = min(normalizedLastPeriodStart, normalizedReferenceDate)
            let days = calendar.dateComponents(
                [.day],
                from: clampedStartDate,
                to: normalizedReferenceDate
            ).day ?? 0

            return (days % safeCycleLength) + 1
        }

        let days = calendar.dateComponents(
            [.day],
            from: normalizedLastPeriodStart,
            to: normalizedReferenceDate
        ).day ?? 0

        guard days >= 0 else {
            let adjusted = ((days % safeCycleLength) + safeCycleLength) % safeCycleLength
            return adjusted + 1
        }

        return (days % safeCycleLength) + 1
    }

    nonisolated func phase(cycleDay: Int, periodDuration: Int, cycleLength: Int) -> CyclePhase {
        let safeCycleLength = validatedCycleLength(cycleLength) ?? fallbackCycleLength
        let safeCycleDay = min(max(cycleDay, 1), safeCycleLength)
        let safePeriodDuration = min(
            validatedPeriodDuration(periodDuration) ?? fallbackPeriodDuration,
            safeCycleLength
        )
        let ovulationStart = predictedOvulationDay(for: safeCycleLength)
        let ovulationEnd = min(safeCycleLength, ovulationStart + ovulationWindowLength - 1)

        switch safeCycleDay {
        case 1...safePeriodDuration:
            return .menstruation
        case let day where day < ovulationStart:
            return .follicular
        case let day where day <= ovulationEnd:
            return .ovulation
        default:
            return .luteal
        }
    }

    nonisolated func adaptiveCycleLength(from records: [CycleRecord]) -> Int {
        adaptiveCycleLengthValue(from: records) ?? fallbackCycleLength
    }

    nonisolated func adaptivePeriodDuration(from records: [CycleRecord]) -> Int? {
        let validDurations = chronologicallySortedObservedRecords(from: records)
            .map(\.periodDuration)
            .filter { validPeriodDurationRange.contains($0) }

        return weightedAverage(of: validDurations)
    }

    nonisolated func confidence(from records: [CycleRecord]) -> ConfidenceLevel {
        let lengths = observedCycleLengths(from: records)

        guard lengths.count >= 3 else {
            return .low
        }

        let recent = Array(lengths.suffix(8))
        let mean = Double(recent.reduce(0, +)) / Double(recent.count)
        let variance = recent
            .map { pow(Double($0) - mean, 2) }
            .reduce(0, +) / Double(recent.count)
        let standardDeviation = sqrt(variance)
        let sampleSizeSupportsHighConfidence = recent.count >= 5

        switch standardDeviation {
        case ..<2.5:
            return sampleSizeSupportsHighConfidence ? .high : .medium
        case ..<5:
            return .medium
        default:
            return .low
        }
    }

    struct ForecastDay: Identifiable {
        nonisolated var id: Date { date }
        let date: Date
        let cycleDay: Int
        let predictedCycleLength: Int
        let phase: CyclePhase
        let energyScore: Int
        let strengthScore: Int
        let isPredictedPeriodStart: Bool
        let isPredictedPeriodWindow: Bool
        let isPredictedOvulation: Bool
        let isPredictedOvulationWindow: Bool
    }

    nonisolated func forecast(
        settings: CycleSettings,
        cycleLength: Int,
        periodDuration: Int,
        days: Int = 90
    ) -> [ForecastDay] {
        PredictionDebug.measure(
            "CycleCalculator.forecast.manual",
            metadata: [
                "days": "\(days)",
                "cycleLength": "\(cycleLength)",
                "periodDuration": "\(periodDuration)",
            ]
        ) {
            guard days > 0 else {
                return []
            }

            let safeCycleLength = validatedCycleLength(cycleLength) ?? fallbackCycleLength
            let safePeriodDuration = min(
                validatedPeriodDuration(periodDuration) ?? fallbackPeriodDuration,
                safeCycleLength
            )
            let calendar = Calendar.current
            let today = calendar.startOfDay(for: .now)
            let ovulationDay = predictedOvulationDay(for: safeCycleLength)

            return (0..<days).compactMap { offset in
                guard let date = calendar.date(byAdding: .day, value: offset, to: today) else {
                    return nil
                }

                let day = cycleDay(
                    from: settings.lastPeriodStartDate,
                    cycleLength: safeCycleLength,
                    referenceDate: date
                )
                let currentPhase = phase(
                    cycleDay: day,
                    periodDuration: safePeriodDuration,
                    cycleLength: safeCycleLength
                )

                return ForecastDay(
                    date: date,
                    cycleDay: day,
                    predictedCycleLength: safeCycleLength,
                    phase: currentPhase,
                    energyScore: currentPhase.energyScore,
                    strengthScore: currentPhase.strengthScore,
                    isPredictedPeriodStart: day == 1,
                    isPredictedPeriodWindow: day >= max(1, 1 - predictionCycleSafetyBuffer) && day <= min(safeCycleLength, 1 + predictionCycleSafetyBuffer),
                    isPredictedOvulation: day == ovulationDay,
                    isPredictedOvulationWindow: day >= ovulationDay && day < (ovulationDay + ovulationWindowLength)
                )
            }
        }
    }

    nonisolated func forecast(
        settings: CycleSettings,
        records: [CycleRecord],
        startDate: Date = .now,
        days: Int = 90
    ) -> [ForecastDay] {
        PredictionDebug.measure(
            "CycleCalculator.forecast.records",
            metadata: [
                "days": "\(days)",
                "records": "\(records.count)",
            ]
        ) {
            guard days > 0 else {
                return []
            }

            let calendar = Calendar.current
            let normalizedStartDate = calendar.startOfDay(for: startDate)
            let lastDate = calendar.date(byAdding: .day, value: days - 1, to: normalizedStartDate) ?? normalizedStartDate
            let cycles = predictedCycles(
                settings: settings,
                records: records,
                count: predictionCycleCount(
                    settings: settings,
                    records: records,
                    covering: lastDate
                )
            )
            let futurePeriodWindows = Array(cycles.dropFirst().map(\.periodWindow))
            let ovulationWindows = cycles.map(\.ovulationWindow)

            return (0..<days).compactMap { offset in
                guard let date = calendar.date(byAdding: .day, value: offset, to: normalizedStartDate) else {
                    return nil
                }

                let normalizedDate = calendar.startOfDay(for: date)
                let cycle = predictedCycle(
                    containing: normalizedDate,
                    in: cycles
                ) ?? cycles.first

                guard let cycle else {
                    return nil
                }

                let cycleDay = cycleDay(
                    from: cycle.startDate,
                    cycleLength: cycle.cycleLength,
                    referenceDate: normalizedDate
                )
                let currentPhase = phase(
                    cycleDay: cycleDay,
                    periodDuration: cycle.periodDuration,
                    cycleLength: cycle.cycleLength
                )

                return ForecastDay(
                    date: normalizedDate,
                    cycleDay: cycleDay,
                    predictedCycleLength: cycle.cycleLength,
                    phase: currentPhase,
                    energyScore: currentPhase.energyScore,
                    strengthScore: currentPhase.strengthScore,
                    isPredictedPeriodStart: futurePeriodWindows.contains {
                        isSameDay($0.centerDate, normalizedDate, calendar: calendar)
                    } || isSameDay(cycle.startDate, normalizedDate, calendar: calendar),
                    isPredictedPeriodWindow: futurePeriodWindows.contains {
                        $0.contains(normalizedDate, calendar: calendar)
                    },
                    isPredictedOvulation: ovulationWindows.contains {
                        isSameDay($0.centerDate, normalizedDate, calendar: calendar)
                    },
                    isPredictedOvulationWindow: ovulationWindows.contains {
                        $0.contains(normalizedDate, calendar: calendar)
                    }
                )
            }
        }
    }

    nonisolated func predictedCycles(
        settings: CycleSettings,
        records: [CycleRecord],
        count: Int = 4
    ) -> [PredictedCycle] {
        PredictionDebug.measure(
            "CycleCalculator.predictedCycles",
            metadata: [
                "count": "\(count)",
                "records": "\(records.count)",
            ]
        ) {
            guard count > 0 else {
                return []
            }

            let calendar = Calendar.current
            let model = predictionModel(settings: settings, records: records)
            let anchor = calendar.startOfDay(for: settings.lastPeriodStartDate)
            var cycles: [PredictedCycle] = []
            var currentStartDate = anchor

            for cycleIndex in 0..<count {
                let cycleLength = predictedCycleLength(for: cycleIndex, model: model)
                let horizonIndex = max(0, cycleIndex - 1)
                let cycleConfidence = cycleIndex == 0
                    ? model.confidence
                    : degradedConfidence(base: model.confidence, horizonIndex: horizonIndex)
                let periodHalfWidth = cycleIndex == 0 ? 0 : periodWindowHalfWidth(model: model, horizonIndex: horizonIndex)
                let periodWindow = predictionWindow(
                    centerDate: currentStartDate,
                    halfWidthDays: periodHalfWidth,
                    confidence: cycleIndex == 0 ? model.confidence : cycleConfidence,
                    horizonIndex: horizonIndex,
                    calendar: calendar
                )
                let ovulationCenterDate = calendar.date(
                    byAdding: .day,
                    value: predictedOvulationDay(for: cycleLength) - 1,
                    to: currentStartDate
                ) ?? currentStartDate
                let ovulationWindow = predictionWindow(
                    centerDate: ovulationCenterDate,
                    halfWidthDays: ovulationWindowHalfWidth(model: model, horizonIndex: horizonIndex),
                    confidence: cycleConfidence,
                    horizonIndex: horizonIndex,
                    calendar: calendar
                )

                cycles.append(
                    PredictedCycle(
                        cycleIndex: cycleIndex,
                        startDate: currentStartDate,
                        cycleLength: cycleLength,
                        periodDuration: model.periodDuration,
                        periodWindow: periodWindow,
                        ovulationWindow: ovulationWindow,
                        confidence: cycleConfidence
                    )
                )

                currentStartDate = calendar.date(
                    byAdding: .day,
                    value: cycleLength,
                    to: currentStartDate
                ) ?? currentStartDate
            }

            return cycles
        }
    }

    nonisolated func nextPeriodWindow(
        settings: CycleSettings,
        records: [CycleRecord],
        referenceDate: Date = .now
    ) -> PredictionWindow? {
        PredictionDebug.measure("CycleCalculator.nextPeriodWindow") {
            let normalizedReferenceDate = Calendar.current.startOfDay(for: referenceDate)
            return predictedCycles(settings: settings, records: records, count: 18)
                .dropFirst()
                .map(\.periodWindow)
                .first { window in
                    window.latestDate >= normalizedReferenceDate
                }
        }
    }

    nonisolated func nextOvulationWindow(
        settings: CycleSettings,
        records: [CycleRecord],
        referenceDate: Date = .now
    ) -> PredictionWindow? {
        PredictionDebug.measure("CycleCalculator.nextOvulationWindow") {
            let normalizedReferenceDate = Calendar.current.startOfDay(for: referenceDate)
            return predictedCycles(settings: settings, records: records, count: 18)
                .map(\.ovulationWindow)
                .first { window in
                    window.latestDate >= normalizedReferenceDate
                }
        }
    }

    nonisolated func daysUntilNextPeriod(currentCycleDay: Int, cycleLength: Int) -> Int {
        let safeCycleLength = validatedCycleLength(cycleLength) ?? fallbackCycleLength
        let safeCycleDay = min(max(currentCycleDay, 1), safeCycleLength)
        return safeCycleLength - safeCycleDay + 1
    }

    nonisolated func daysUntilNextPeriod(
        settings: CycleSettings,
        records: [CycleRecord],
        referenceDate: Date = .now
    ) -> Int {
        let normalizedReferenceDate = Calendar.current.startOfDay(for: referenceDate)

        guard let nextWindow = nextPeriodWindow(
            settings: settings,
            records: records,
            referenceDate: normalizedReferenceDate
        ) else {
            let cycleLength = effectiveCycleLength(settings: settings, records: records)
            let currentCycleDay = cycleDay(
                from: settings.lastPeriodStartDate,
                cycleLength: cycleLength,
                referenceDate: normalizedReferenceDate
            )
            return daysUntilNextPeriod(currentCycleDay: currentCycleDay, cycleLength: cycleLength)
        }

        if nextWindow.contains(normalizedReferenceDate) {
            return 0
        }

        return max(0, dayDistance(from: normalizedReferenceDate, to: nextWindow.centerDate))
    }

    nonisolated func daysUntilOvulation(currentCycleDay: Int, cycleLength: Int) -> Int {
        let safeCycleLength = validatedCycleLength(cycleLength) ?? fallbackCycleLength
        let safeCycleDay = min(max(currentCycleDay, 1), safeCycleLength)
        let ovulationDay = predictedOvulationDay(for: safeCycleLength)
        let difference = ovulationDay - safeCycleDay
        return difference >= 0 ? difference : difference + safeCycleLength
    }

    nonisolated func daysUntilOvulation(
        settings: CycleSettings,
        records: [CycleRecord],
        referenceDate: Date = .now
    ) -> Int {
        let normalizedReferenceDate = Calendar.current.startOfDay(for: referenceDate)

        guard let nextWindow = nextOvulationWindow(
            settings: settings,
            records: records,
            referenceDate: normalizedReferenceDate
        ) else {
            let cycleLength = effectiveCycleLength(settings: settings, records: records)
            let currentCycleDay = cycleDay(
                from: settings.lastPeriodStartDate,
                cycleLength: cycleLength,
                referenceDate: normalizedReferenceDate
            )
            return daysUntilOvulation(currentCycleDay: currentCycleDay, cycleLength: cycleLength)
        }

        if nextWindow.contains(normalizedReferenceDate) {
            return 0
        }

        return max(0, dayDistance(from: normalizedReferenceDate, to: nextWindow.centerDate))
    }

    nonisolated func predictedOvulationDay(for cycleLength: Int) -> Int {
        let safeCycleLength = validatedCycleLength(cycleLength) ?? fallbackCycleLength
        return max(1, min(safeCycleLength, safeCycleLength - 13))
    }

    nonisolated func powerWindowRange(cycleLength: Int) -> ClosedRange<Int> {
        let safeCycleLength = validatedCycleLength(cycleLength) ?? fallbackCycleLength
        let startDay = min(4, safeCycleLength)
        let endDay = min(12, safeCycleLength)
        return startDay...max(startDay, endDay)
    }

    nonisolated func isPowerWindow(cycleDay: Int, cycleLength: Int) -> Bool {
        powerWindowRange(cycleLength: cycleLength).contains(cycleDay)
    }

    nonisolated private func predictionModel(
        settings: CycleSettings,
        records: [CycleRecord]
    ) -> PredictionModel {
        let baseCycleLength = effectiveCycleLength(settings: settings, records: records)
        let periodDuration = effectivePeriodDuration(settings: settings, records: records)
        let observedLengths = observedCycleLengths(from: records)
        let recentLengths = Array(observedLengths.suffix(recentCycleLimit))
        let variabilityCenter = Double(baseCycleLength)
        let variability = max(
            0.5,
            meanAbsoluteDeviation(of: recentLengths, center: variabilityCenter)
        )
        let currentCycleLength = switch settings.calculationMode {
        case .manual:
            baseCycleLength
        case .automatic:
            currentCycleLengthPrediction(
                baseCycleLength: baseCycleLength,
                observedLengths: observedLengths,
                variability: variability
            )
        }

        return PredictionModel(
            baseCycleLength: baseCycleLength,
            currentCycleLength: currentCycleLength,
            periodDuration: periodDuration,
            variability: variability,
            confidence: confidence(from: records)
        )
    }

    nonisolated private func currentCycleLengthPrediction(
        baseCycleLength: Int,
        observedLengths: [Int],
        variability: Double
    ) -> Int {
        guard let mostRecentObservedLength = observedLengths.last else {
            return baseCycleLength
        }

        let responsiveness = max(0.50, min(0.85, 0.85 - max(0, variability - 1.0) * 0.08))
        let adjustedLength = Double(baseCycleLength)
            + (Double(mostRecentObservedLength) - Double(baseCycleLength)) * responsiveness

        return clampedCycleLength(Int(round(adjustedLength)))
    }

    nonisolated private func predictedCycleLength(
        for cycleIndex: Int,
        model: PredictionModel
    ) -> Int {
        guard cycleIndex > 0 else {
            return model.currentCycleLength
        }

        let deviation = Double(model.currentCycleLength - model.baseCycleLength)
        let revertedLength = Double(model.baseCycleLength)
            + deviation * pow(futureCycleMeanReversion, Double(cycleIndex))

        return clampedCycleLength(Int(round(revertedLength)))
    }

    nonisolated private func periodWindowHalfWidth(
        model: PredictionModel,
        horizonIndex: Int
    ) -> Int {
        let effectiveConfidence = degradedConfidence(
            base: model.confidence,
            horizonIndex: horizonIndex
        )
        let baseHalfWidth: Int = switch effectiveConfidence {
        case .high: 1
        case .medium: 2
        case .low: 3
        }
        let variabilityExpansion: Int = switch model.variability {
        case ..<1.75: 0
        case ..<2.75: 1
        case ..<4.0: 2
        default: 3
        }

        return min(6, baseHalfWidth + variabilityExpansion + min(2, horizonIndex))
    }

    nonisolated private func ovulationWindowHalfWidth(
        model: PredictionModel,
        horizonIndex: Int
    ) -> Int {
        min(5, max(1, periodWindowHalfWidth(model: model, horizonIndex: horizonIndex) + 1))
    }

    nonisolated private func degradedConfidence(
        base: ConfidenceLevel,
        horizonIndex: Int
    ) -> ConfidenceLevel {
        guard horizonIndex > 0 else {
            return base
        }

        let degradeCount = horizonIndex >= 3 ? 2 : 1
        var current = base

        for _ in 0..<degradeCount {
            current = switch current {
            case .high: .medium
            case .medium, .low: .low
            }
        }

        return current
    }

    nonisolated private func predictionWindow(
        centerDate: Date,
        halfWidthDays: Int,
        confidence: ConfidenceLevel,
        horizonIndex: Int,
        calendar: Calendar
    ) -> PredictionWindow {
        let normalizedCenterDate = calendar.startOfDay(for: centerDate)
        let earliestDate = calendar.date(
            byAdding: .day,
            value: -halfWidthDays,
            to: normalizedCenterDate
        ) ?? normalizedCenterDate
        let latestDate = calendar.date(
            byAdding: .day,
            value: halfWidthDays,
            to: normalizedCenterDate
        ) ?? normalizedCenterDate

        return PredictionWindow(
            centerDate: normalizedCenterDate,
            earliestDate: earliestDate,
            latestDate: latestDate,
            halfWidthDays: halfWidthDays,
            confidence: confidence,
            horizonIndex: horizonIndex
        )
    }

    nonisolated private func predictionCycleCount(
        settings: CycleSettings,
        records: [CycleRecord],
        covering endDate: Date
    ) -> Int {
        let anchor = Calendar.current.startOfDay(for: settings.lastPeriodStartDate)
        let daysToCover = max(0, dayDistance(from: anchor, to: endDate))
        let approximateCycleLength = max(21, effectiveCycleLength(settings: settings, records: records))
        let projectedCycleCount = Int(ceil(Double(daysToCover) / Double(approximateCycleLength)))
        return max(3, projectedCycleCount + predictionCycleSafetyBuffer)
    }

    nonisolated private func predictedCycle(
        containing date: Date,
        in cycles: [PredictedCycle]
    ) -> PredictedCycle? {
        guard cycles.isEmpty == false else {
            return nil
        }

        for (index, cycle) in cycles.enumerated() {
            let nextStartDate = cycles.indices.contains(index + 1)
                ? cycles[index + 1].startDate
                : Calendar.current.date(byAdding: .day, value: cycle.cycleLength, to: cycle.startDate)

            guard let nextStartDate else {
                continue
            }

            if date >= cycle.startDate && date < nextStartDate {
                return cycle
            }
        }

        return date < cycles[0].startDate ? cycles[0] : cycles.last
    }

    nonisolated private func adaptiveCycleLengthValue(from records: [CycleRecord]) -> Int? {
        let validLengths = observedCycleLengths(from: records)

        guard validLengths.isEmpty == false else {
            return nil
        }

        guard validLengths.count > 1 else {
            return validLengths[0]
        }

        let recent = Array(validLengths.suffix(recentCycleLimit))
        let weightedMean = weightedAverageDouble(of: recent)
        let recentMedian = median(of: Array(recent.suffix(5))) ?? weightedMean
        let blendedLength = (weightedMean * 0.75) + (recentMedian * 0.25)

        return clampedCycleLength(Int(round(blendedLength)))
    }

    nonisolated private func observedCycleLengths(from records: [CycleRecord]) -> [Int] {
        chronologicallySortedObservedRecords(from: records)
            .compactMap(\.calculatedLength)
            .filter(validCycleLengthRange.contains)
    }

    nonisolated private func chronologicallySortedObservedRecords(from records: [CycleRecord]) -> [CycleRecord] {
        records
            .filter { $0.source != "seed" }
            .sorted { $0.startDate < $1.startDate }
    }

    nonisolated private func weightedAverage(of values: [Int], recentLimit: Int = 6) -> Int? {
        guard values.isEmpty == false else {
            return nil
        }

        return Int(round(weightedAverageDouble(of: Array(values.suffix(recentLimit)))))
    }

    nonisolated private func weightedAverageDouble(of values: [Int]) -> Double {
        guard values.isEmpty == false else {
            return Double(fallbackCycleLength)
        }

        let totalWeight = values.count * (values.count + 1) / 2
        let weightedSum = values.enumerated().reduce(0) { partialResult, item in
            partialResult + item.element * (item.offset + 1)
        }

        return Double(weightedSum) / Double(totalWeight)
    }

    nonisolated private func median(of values: [Int]) -> Double? {
        guard values.isEmpty == false else {
            return nil
        }

        let sortedValues = values.sorted()
        let middleIndex = sortedValues.count / 2

        if sortedValues.count.isMultiple(of: 2) {
            return Double(sortedValues[middleIndex - 1] + sortedValues[middleIndex]) / 2.0
        }

        return Double(sortedValues[middleIndex])
    }

    nonisolated private func meanAbsoluteDeviation(of values: [Int], center: Double) -> Double {
        guard values.isEmpty == false else {
            return 0
        }

        let totalDeviation = values.reduce(0.0) { partialResult, value in
            partialResult + abs(Double(value) - center)
        }

        return totalDeviation / Double(values.count)
    }

    nonisolated private func clampedCycleLength(_ value: Int) -> Int {
        min(validCycleLengthRange.upperBound, max(validCycleLengthRange.lowerBound, value))
    }

    nonisolated private func dayDistance(from startDate: Date, to endDate: Date) -> Int {
        Calendar.current.dateComponents(
            [.day],
            from: Calendar.current.startOfDay(for: startDate),
            to: Calendar.current.startOfDay(for: endDate)
        ).day ?? 0
    }

    nonisolated private func isSameDay(_ lhs: Date, _ rhs: Date, calendar: Calendar) -> Bool {
        calendar.isDate(lhs, inSameDayAs: rhs)
    }

    nonisolated private func validatedCycleLength(_ value: Int?) -> Int? {
        guard let value, validCycleLengthRange.contains(value) else {
            return nil
        }

        return value
    }

    nonisolated private func validatedPeriodDuration(_ value: Int?) -> Int? {
        guard let value, validPeriodDurationRange.contains(value) else {
            return nil
        }

        return value
    }
}
