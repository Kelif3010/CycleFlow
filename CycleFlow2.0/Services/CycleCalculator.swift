import Foundation

struct CycleCalculator {
    private let fallbackCycleLength = 29
    private let fallbackPeriodDuration = 5
    private let validCycleLengthRange = 21...45
    private let validPeriodDurationRange = 1...14
    private let ovulationWindowLength = 3

    func effectiveCycleLength(settings: CycleSettings, records: [CycleRecord]) -> Int {
        let validatedManualCycleLength = validatedCycleLength(settings.manualCycleLength)
        let observedCycleLength = adaptiveCycleLengthValue(from: records)

        return switch settings.calculationMode {
        case .automatic:
            observedCycleLength ?? validatedManualCycleLength ?? fallbackCycleLength
        case .manual:
            validatedManualCycleLength ?? observedCycleLength ?? fallbackCycleLength
        }
    }

    func effectivePeriodDuration(settings: CycleSettings, records: [CycleRecord]) -> Int {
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

    func cycleDay(from lastPeriodStart: Date, cycleLength: Int, referenceDate: Date = .now) -> Int {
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

    func phase(cycleDay: Int, periodDuration: Int, cycleLength: Int) -> CyclePhase {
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

    func adaptiveCycleLength(from records: [CycleRecord]) -> Int {
        adaptiveCycleLengthValue(from: records) ?? 29
    }

    func adaptivePeriodDuration(from records: [CycleRecord]) -> Int? {
        let validDurations = chronologicallySortedObservedRecords(from: records)
            .map(\.periodDuration)
            .filter { (1...14).contains($0) }

        return weightedAverage(of: validDurations)
    }

    func confidence(from records: [CycleRecord]) -> ConfidenceLevel {
        let lengths = chronologicallySortedObservedRecords(from: records)
            .compactMap(\.calculatedLength)
            .filter { $0 >= 21 && $0 <= 45 }

        guard lengths.count >= 3 else {
            return .low
        }

        let mean = Double(lengths.reduce(0, +)) / Double(lengths.count)
        let variance = lengths
            .map { pow(Double($0) - mean, 2) }
            .reduce(0, +) / Double(lengths.count)
        let standardDeviation = sqrt(variance)
        let sampleSizeSupportsHighConfidence = lengths.count >= 4

        switch standardDeviation {
        case ..<3:
            return sampleSizeSupportsHighConfidence ? .high : .medium
        case ..<6:
            return .medium
        default:
            return .low
        }
    }

    struct ForecastDay: Identifiable {
        var id: Date { date }
        let date: Date
        let cycleDay: Int
        let phase: CyclePhase
        let energyScore: Int
        let strengthScore: Int
        let isPredictedPeriodStart: Bool
        let isPredictedOvulation: Bool
    }

    func forecast(
        settings: CycleSettings,
        cycleLength: Int,
        periodDuration: Int,
        days: Int = 90
    ) -> [ForecastDay] {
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
                phase: currentPhase,
                energyScore: currentPhase.energyScore,
                strengthScore: currentPhase.strengthScore,
                isPredictedPeriodStart: day == 1,
                isPredictedOvulation: day == ovulationDay
            )
        }
    }

    func daysUntilNextPeriod(currentCycleDay: Int, cycleLength: Int) -> Int {
        let safeCycleLength = validatedCycleLength(cycleLength) ?? fallbackCycleLength
        let safeCycleDay = min(max(currentCycleDay, 1), safeCycleLength)
        return safeCycleLength - safeCycleDay + 1
    }

    func daysUntilOvulation(currentCycleDay: Int, cycleLength: Int) -> Int {
        let safeCycleLength = validatedCycleLength(cycleLength) ?? fallbackCycleLength
        let safeCycleDay = min(max(currentCycleDay, 1), safeCycleLength)
        let ovulationDay = predictedOvulationDay(for: safeCycleLength)
        let difference = ovulationDay - safeCycleDay
        return difference >= 0 ? difference : difference + safeCycleLength
    }

    func predictedOvulationDay(for cycleLength: Int) -> Int {
        let safeCycleLength = validatedCycleLength(cycleLength) ?? fallbackCycleLength
        return max(1, min(safeCycleLength, safeCycleLength - 13))
    }

    private func adaptiveCycleLengthValue(from records: [CycleRecord]) -> Int? {
        let validLengths = chronologicallySortedObservedRecords(from: records)
            .compactMap(\.calculatedLength)
            .filter { $0 >= 21 && $0 <= 45 }

        return weightedAverage(of: validLengths)
    }

    private func chronologicallySortedObservedRecords(from records: [CycleRecord]) -> [CycleRecord] {
        records
            .filter { $0.source != "seed" }
            .sorted { $0.startDate < $1.startDate }
    }

    private func weightedAverage(of values: [Int], recentLimit: Int = 6) -> Int? {
        guard values.isEmpty == false else {
            return nil
        }

        let recent = Array(values.suffix(recentLimit))
        let totalWeight = recent.count * (recent.count + 1) / 2
        let weightedSum = recent.enumerated().reduce(0) { partialResult, item in
            partialResult + item.element * (item.offset + 1)
        }

        return Int(round(Double(weightedSum) / Double(totalWeight)))
    }

    private func validatedCycleLength(_ value: Int?) -> Int? {
        guard let value, validCycleLengthRange.contains(value) else {
            return nil
        }

        return value
    }

    private func validatedPeriodDuration(_ value: Int?) -> Int? {
        guard let value, validPeriodDurationRange.contains(value) else {
            return nil
        }

        return value
    }
}
