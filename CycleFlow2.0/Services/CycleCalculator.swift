import Foundation

struct CycleCalculator {
    func effectiveCycleLength(settings: CycleSettings, records: [CycleRecord]) -> Int {
        switch settings.calculationMode {
        case .automatic:
            adaptiveCycleLengthValue(from: records) ?? settings.manualCycleLength ?? 29
        case .manual:
            settings.manualCycleLength ?? adaptiveCycleLengthValue(from: records) ?? 29
        }
    }

    func effectivePeriodDuration(settings: CycleSettings, records: [CycleRecord]) -> Int {
        switch settings.calculationMode {
        case .automatic:
            adaptivePeriodDuration(from: records)
                ?? settings.manualPeriodDuration
                ?? records.first?.periodDuration
                ?? 5
        case .manual:
            settings.manualPeriodDuration
                ?? adaptivePeriodDuration(from: records)
                ?? records.first?.periodDuration
                ?? 5
        }
    }

    func cycleDay(from lastPeriodStart: Date, cycleLength: Int, referenceDate: Date = .now) -> Int {
        let calendar = Calendar.current
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: lastPeriodStart),
            to: calendar.startOfDay(for: referenceDate)
        ).day ?? 0

        guard days >= 0 else {
            let adjusted = ((days % cycleLength) + cycleLength) % cycleLength
            return adjusted + 1
        }

        return (days % cycleLength) + 1
    }

    func phase(cycleDay: Int, periodDuration: Int, cycleLength: Int) -> CyclePhase {
        precondition(cycleDay >= 1 && cycleDay <= cycleLength)
        let ovulationStart = cycleLength - 14
        let ovulationEnd = ovulationStart + 3

        switch cycleDay {
        case 1...periodDuration:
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

        switch standardDeviation {
        case ..<3:
            return .high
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
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let ovulationDay = cycleLength - 14

        return (0..<days).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: today) else {
                return nil
            }

            let day = cycleDay(
                from: settings.lastPeriodStartDate,
                cycleLength: cycleLength,
                referenceDate: date
            )
            let currentPhase = phase(
                cycleDay: day,
                periodDuration: periodDuration,
                cycleLength: cycleLength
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
        cycleLength - currentCycleDay + 1
    }

    func daysUntilOvulation(currentCycleDay: Int, cycleLength: Int) -> Int {
        let ovulationDay = cycleLength - 14
        let difference = ovulationDay - currentCycleDay
        return difference >= 0 ? difference : difference + cycleLength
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
}
