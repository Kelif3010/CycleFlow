import Foundation

struct BodyMetricAnalyzer {
    struct Summary {
        let latestMetric: BodyMetric
        let latestWeight: Double
        let deltaKg: Double?
        let windowDays: Int
        let retentionContext: RetentionContext
    }

    enum RetentionContext {
        case likelyLutealRetention
        case possibleLutealRetention
        case possiblePeriodFluctuation
        case neutral
    }

    private let calendar: Calendar
    private let summaryWindowDays: Int
    private let staleThresholdDays: Int

    init(
        calendar: Calendar = .current,
        summaryWindowDays: Int = 7,
        staleThresholdDays: Int = 30
    ) {
        self.calendar = calendar
        self.summaryWindowDays = summaryWindowDays
        self.staleThresholdDays = staleThresholdDays
    }

    func summary(from metrics: [BodyMetric], referenceDate: Date = .now) -> Summary? {
        let preferredMetrics = preferredMetricsByDay(from: metrics)

        guard let latestMetric = preferredMetrics.first,
              let latestWeight = latestMetric.weight else {
            return nil
        }

        let latestDay = calendar.startOfDay(for: latestMetric.date)
        let referenceDay = calendar.startOfDay(for: referenceDate)
        let ageInDays = calendar.dateComponents([.day], from: latestDay, to: referenceDay).day ?? staleThresholdDays + 1

        guard ageInDays <= staleThresholdDays else {
            return nil
        }

        let baselineMetric = baselineMetric(from: preferredMetrics, relativeTo: latestMetric.date)
        let deltaKg: Double?

        if let baselineMetric,
           baselineMetric.id != latestMetric.id,
           let baselineWeight = baselineMetric.weight {
            deltaKg = latestWeight - baselineWeight
        } else {
            deltaKg = nil
        }

        return Summary(
            latestMetric: latestMetric,
            latestWeight: latestWeight,
            deltaKg: deltaKg,
            windowDays: summaryWindowDays,
            retentionContext: retentionContext(for: latestMetric, deltaKg: deltaKg)
        )
    }

    func preferredMetricsByDay(from metrics: [BodyMetric]) -> [BodyMetric] {
        let groupedMetrics = Dictionary(grouping: metrics.filter { $0.weight != nil }) { metric in
            calendar.startOfDay(for: metric.date)
        }

        return groupedMetrics.values
            .compactMap(preferredMetric(from:))
            .sorted { $0.date > $1.date }
    }

    private func preferredMetric(from metrics: [BodyMetric]) -> BodyMetric? {
        let manualMetric = metrics
            .filter { $0.source == .manual }
            .max { $0.date < $1.date }

        return manualMetric ?? metrics.max { $0.date < $1.date }
    }

    private func baselineMetric(from metrics: [BodyMetric], relativeTo latestDate: Date) -> BodyMetric? {
        guard let windowStart = calendar.date(byAdding: .day, value: -summaryWindowDays, to: latestDate) else {
            return nil
        }

        return metrics
            .filter { metric in
                metric.date < latestDate &&
                metric.date >= windowStart &&
                metric.weight != nil
            }
            .min { $0.date < $1.date }
    }

    private func retentionContext(for metric: BodyMetric, deltaKg: Double?) -> RetentionContext {
        switch metric.phase {
        case .luteal where metric.isBloated:
            return .likelyLutealRetention
        case .luteal where (deltaKg ?? 0) >= 0.6:
            return .possibleLutealRetention
        case .menstruation where metric.isBloated || (deltaKg ?? 0) >= 0.4:
            return .possiblePeriodFluctuation
        default:
            return .neutral
        }
    }
}
