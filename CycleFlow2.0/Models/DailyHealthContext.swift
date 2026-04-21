import Foundation
import SwiftData

@Model
final class DailyHealthContext {
    var id: UUID = UUID()
    var date: Date = Date()
    var sleepDurationHours: Double? = nil
    var sleepStartDate: Date? = nil
    var wakeUpDate: Date? = nil
    var sleepConsistencyScore: Double? = nil
    var sleepScheduleVarianceMinutes: Double? = nil
    var deepSleepMinutes: Double? = nil
    var remSleepMinutes: Double? = nil
    var breathingRateDuringSleep: Double? = nil
    var restingHeartRate: Double? = nil
    var heartRateVariability: Double? = nil
    var temperatureMeasurementCelsius: Double? = nil
    var stepCount: Double? = nil
    var walkingRunningDistanceKilometers: Double? = nil
    var activeEnergyKilocalories: Double? = nil
    var phaseRaw: String? = nil
    var cycleDay: Int? = nil
    var updatedAt: Date = Date()

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        sleepDurationHours: Double? = nil,
        sleepStartDate: Date? = nil,
        wakeUpDate: Date? = nil,
        sleepConsistencyScore: Double? = nil,
        sleepScheduleVarianceMinutes: Double? = nil,
        deepSleepMinutes: Double? = nil,
        remSleepMinutes: Double? = nil,
        breathingRateDuringSleep: Double? = nil,
        restingHeartRate: Double? = nil,
        heartRateVariability: Double? = nil,
        temperatureMeasurementCelsius: Double? = nil,
        stepCount: Double? = nil,
        walkingRunningDistanceKilometers: Double? = nil,
        activeEnergyKilocalories: Double? = nil,
        phaseRaw: String? = nil,
        cycleDay: Int? = nil,
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.date = date
        self.sleepDurationHours = sleepDurationHours
        self.sleepStartDate = sleepStartDate
        self.wakeUpDate = wakeUpDate
        self.sleepConsistencyScore = sleepConsistencyScore
        self.sleepScheduleVarianceMinutes = sleepScheduleVarianceMinutes
        self.deepSleepMinutes = deepSleepMinutes
        self.remSleepMinutes = remSleepMinutes
        self.breathingRateDuringSleep = breathingRateDuringSleep
        self.restingHeartRate = restingHeartRate
        self.heartRateVariability = heartRateVariability
        self.temperatureMeasurementCelsius = temperatureMeasurementCelsius
        self.stepCount = stepCount
        self.walkingRunningDistanceKilometers = walkingRunningDistanceKilometers
        self.activeEnergyKilocalories = activeEnergyKilocalories
        self.phaseRaw = phaseRaw
        self.cycleDay = cycleDay
        self.updatedAt = updatedAt
    }

    var phase: CyclePhase? {
        get { phaseRaw.flatMap(CyclePhase.init) }
        set { phaseRaw = newValue?.rawValue }
    }
}
