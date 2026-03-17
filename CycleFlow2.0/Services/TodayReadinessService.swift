import Foundation

struct TodayReadinessFactor: Identifiable {
    enum Impact {
        case positive
        case neutral
        case caution
        case unavailable
    }

    let title: String
    let value: String
    let impact: Impact

    var id: String { title }
}

struct TodayReadinessState {
    enum Band {
        case high
        case medium
        case low
    }

    let score: Int
    let band: Band
    let title: String
    let summary: String
    let action: String
    let dataStatus: String
    let factors: [TodayReadinessFactor]
}

struct TodayReadinessService {
    func readiness(
        for phase: CyclePhase,
        snapshot: HealthKitManager.RecoverySnapshot?
    ) -> TodayReadinessState {
        let score = score(for: phase, snapshot: snapshot)
        let band = band(for: score)

        return TodayReadinessState(
            score: score,
            band: band,
            title: title(for: band),
            summary: summary(for: band, phase: phase),
            action: action(for: band),
            dataStatus: dataStatus(for: snapshot),
            factors: factors(for: phase, snapshot: snapshot)
        )
    }

    private func score(
        for phase: CyclePhase,
        snapshot: HealthKitManager.RecoverySnapshot?
    ) -> Int {
        var total = phaseBaseline(for: phase)

        if let sleepHours = snapshot?.averageSleepHours {
            total += sleepAdjustment(for: sleepHours)
        }

        if let restingHeartRate = snapshot?.restingHeartRate {
            total += restingHeartRateAdjustment(for: restingHeartRate)
        }

        if let hrv = snapshot?.heartRateVariability {
            total += hrvAdjustment(for: hrv)
        }

        if let temperatureDelta = snapshot?.temperatureDeltaCelsius {
            total += temperatureAdjustment(
                for: temperatureDelta,
                phase: phase,
                confirmed: snapshot?.isLutealTemperatureConfirmed ?? false
            )
        }

        return min(max(total, 20), 95)
    }

    private func band(for score: Int) -> TodayReadinessState.Band {
        switch score {
        case 75...:
            .high
        case 55...74:
            .medium
        default:
            .low
        }
    }

    private func phaseBaseline(for phase: CyclePhase) -> Int {
        switch phase {
        case .ovulation:
            80
        case .follicular:
            72
        case .luteal:
            63
        case .menstruation:
            56
        }
    }

    private func sleepAdjustment(for hours: Double) -> Int {
        switch hours {
        case 8...:
            8
        case 7..<8:
            5
        case 6..<7:
            0
        case 5..<6:
            -8
        default:
            -14
        }
    }

    private func restingHeartRateAdjustment(for bpm: Double) -> Int {
        switch bpm {
        case ..<58:
            5
        case 58..<65:
            2
        case 65..<73:
            0
        case 73..<79:
            -5
        default:
            -10
        }
    }

    private func hrvAdjustment(for milliseconds: Double) -> Int {
        switch milliseconds {
        case 55...:
            8
        case 40..<55:
            4
        case 28..<40:
            0
        case 20..<28:
            -6
        default:
            -10
        }
    }

    private func temperatureAdjustment(
        for delta: Double,
        phase: CyclePhase,
        confirmed: Bool
    ) -> Int {
        guard confirmed else {
            return 0
        }

        if phase == .luteal, delta >= 0.2 {
            return -4
        }

        if phase == .follicular || phase == .ovulation, delta >= 0.2 {
            return -2
        }

        return 0
    }

    private func title(for band: TodayReadinessState.Band) -> String {
        switch band {
        case .high:
            String(localized: "today.readiness.band.high.title")
        case .medium:
            String(localized: "today.readiness.band.medium.title")
        case .low:
            String(localized: "today.readiness.band.low.title")
        }
    }

    private func summary(for band: TodayReadinessState.Band, phase: CyclePhase) -> String {
        switch band {
        case .high:
            String(
                format: String(localized: "today.readiness.band.high.summary"),
                locale: .current,
                phase.localizedName
            )
        case .medium:
            String(
                format: String(localized: "today.readiness.band.medium.summary"),
                locale: .current,
                phase.localizedName
            )
        case .low:
            String(
                format: String(localized: "today.readiness.band.low.summary"),
                locale: .current,
                phase.localizedName
            )
        }
    }

    private func action(for band: TodayReadinessState.Band) -> String {
        switch band {
        case .high:
            String(localized: "today.readiness.band.high.action")
        case .medium:
            String(localized: "today.readiness.band.medium.action")
        case .low:
            String(localized: "today.readiness.band.low.action")
        }
    }

    private func dataStatus(for snapshot: HealthKitManager.RecoverySnapshot?) -> String {
        guard let snapshot else {
            return String(localized: "today.readiness.data.cycleOnly")
        }

        let availableSignals = [
            snapshot.averageSleepHours,
            snapshot.restingHeartRate,
            snapshot.heartRateVariability,
            snapshot.temperatureDeltaCelsius,
        ]
        .compactMap { $0 }
        .count

        if availableSignals == 0 {
            return String(localized: "today.readiness.data.cycleOnly")
        }

        return String(
            format: String(localized: "today.readiness.data.signals"),
            locale: .current,
            availableSignals
        )
    }

    private func factors(
        for phase: CyclePhase,
        snapshot: HealthKitManager.RecoverySnapshot?
    ) -> [TodayReadinessFactor] {
        [
            TodayReadinessFactor(
                title: String(localized: "today.readiness.factor.phase"),
                value: phase.localizedName,
                impact: phaseImpact(for: phase)
            ),
            TodayReadinessFactor(
                title: String(localized: "settings.recovery.sleep"),
                value: formattedHours(snapshot?.averageSleepHours),
                impact: sleepImpact(for: snapshot?.averageSleepHours)
            ),
            TodayReadinessFactor(
                title: String(localized: "settings.recovery.restingHeartRate"),
                value: formattedBPM(snapshot?.restingHeartRate),
                impact: restingHeartRateImpact(for: snapshot?.restingHeartRate)
            ),
            TodayReadinessFactor(
                title: String(localized: "settings.recovery.hrv"),
                value: formattedMilliseconds(snapshot?.heartRateVariability),
                impact: hrvImpact(for: snapshot?.heartRateVariability)
            ),
            TodayReadinessFactor(
                title: String(localized: "settings.recovery.temperature"),
                value: formattedTemperature(snapshot?.temperatureDeltaCelsius),
                impact: temperatureImpact(
                    for: snapshot?.temperatureDeltaCelsius,
                    phase: phase,
                    confirmed: snapshot?.isLutealTemperatureConfirmed ?? false
                )
            ),
        ]
    }

    private func phaseImpact(for phase: CyclePhase) -> TodayReadinessFactor.Impact {
        switch phase {
        case .ovulation, .follicular:
            .positive
        case .luteal:
            .neutral
        case .menstruation:
            .caution
        }
    }

    private func sleepImpact(for hours: Double?) -> TodayReadinessFactor.Impact {
        guard let hours else {
            return .unavailable
        }
        switch hours {
        case 7...:
            return .positive
        case 6..<7:
            return .neutral
        default:
            return .caution
        }
    }

    private func restingHeartRateImpact(for bpm: Double?) -> TodayReadinessFactor.Impact {
        guard let bpm else {
            return .unavailable
        }
        switch bpm {
        case ..<65:
            return .positive
        case 65..<73:
            return .neutral
        default:
            return .caution
        }
    }

    private func hrvImpact(for milliseconds: Double?) -> TodayReadinessFactor.Impact {
        guard let milliseconds else {
            return .unavailable
        }
        switch milliseconds {
        case 40...:
            return .positive
        case 28..<40:
            return .neutral
        default:
            return .caution
        }
    }

    private func temperatureImpact(
        for delta: Double?,
        phase: CyclePhase,
        confirmed: Bool
    ) -> TodayReadinessFactor.Impact {
        guard let delta else {
            return .unavailable
        }
        guard confirmed else {
            return .neutral
        }
        if phase == .luteal, delta >= 0.2 {
            return .caution
        }
        return .neutral
    }

    private func formattedHours(_ hours: Double?) -> String {
        guard let hours else {
            return String(localized: "today.readiness.unavailable")
        }
        return String(format: String(localized: "settings.recovery.hoursFormat"), locale: .current, hours)
    }

    private func formattedBPM(_ bpm: Double?) -> String {
        guard let bpm else {
            return String(localized: "today.readiness.unavailable")
        }
        return String(format: String(localized: "settings.recovery.bpmFormat"), locale: .current, bpm)
    }

    private func formattedMilliseconds(_ milliseconds: Double?) -> String {
        guard let milliseconds else {
            return String(localized: "today.readiness.unavailable")
        }
        return String(format: String(localized: "settings.recovery.msFormat"), locale: .current, milliseconds)
    }

    private func formattedTemperature(_ delta: Double?) -> String {
        guard let delta else {
            return String(localized: "today.readiness.unavailable")
        }
        return String(format: String(localized: "settings.recovery.temperatureFormat"), locale: .current, delta)
    }
}
