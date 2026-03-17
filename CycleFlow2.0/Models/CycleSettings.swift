import Foundation
import SwiftData

@Model
final class CycleSettings {
    var id: UUID = UUID()
    var calculationModeRaw: String = CycleCalculationMode.automatic.rawValue
    var todaySectionOrderRaw: [String] = TodaySection.defaultOrder.map(\.rawValue)
    var hiddenTodaySectionIDsRaw: [String] = []
    var manualCycleLength: Int? = nil
    var manualPeriodDuration: Int? = nil
    var lastPeriodStartDate: Date = Calendar.current.date(
        byAdding: .day,
        value: -14,
        to: Date()
    ) ?? Date()
    var onboardingCompleted: Bool = false
    var healthKitSyncEnabled: Bool = false
    var notificationsEnabled: Bool = false
    var createdAt: Date = Date()

    init(
        id: UUID = UUID(),
        calculationModeRaw: String = CycleCalculationMode.automatic.rawValue,
        todaySectionOrderRaw: [String] = TodaySection.defaultOrder.map(\.rawValue),
        hiddenTodaySectionIDsRaw: [String] = [],
        manualCycleLength: Int? = nil,
        manualPeriodDuration: Int? = nil,
        lastPeriodStartDate: Date = Calendar.current.date(byAdding: .day, value: -14, to: Date()) ?? Date(),
        onboardingCompleted: Bool = false,
        healthKitSyncEnabled: Bool = false,
        notificationsEnabled: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.calculationModeRaw = calculationModeRaw
        self.todaySectionOrderRaw = todaySectionOrderRaw
        self.hiddenTodaySectionIDsRaw = hiddenTodaySectionIDsRaw
        self.manualCycleLength = manualCycleLength
        self.manualPeriodDuration = manualPeriodDuration
        self.lastPeriodStartDate = lastPeriodStartDate
        self.onboardingCompleted = onboardingCompleted
        self.healthKitSyncEnabled = healthKitSyncEnabled
        self.notificationsEnabled = notificationsEnabled
        self.createdAt = createdAt
    }

    var calculationMode: CycleCalculationMode {
        get { CycleCalculationMode(rawValue: calculationModeRaw) ?? .automatic }
        set { calculationModeRaw = newValue.rawValue }
    }

    var todaySectionOrder: [TodaySection] {
        get {
            let resolved = todaySectionOrderRaw.compactMap(TodaySection.init(rawValue:))
            let missing = TodaySection.defaultOrder.filter { resolved.contains($0) == false }
            let combined = resolved + missing
            return combined.reduce(into: [TodaySection]()) { partialResult, section in
                if partialResult.contains(section) == false {
                    partialResult.append(section)
                }
            }
        }
        set {
            todaySectionOrderRaw = newValue.map(\.rawValue)
        }
    }

    var hiddenTodaySections: Set<TodaySection> {
        get { Set(hiddenTodaySectionIDsRaw.compactMap(TodaySection.init(rawValue:))) }
        set { hiddenTodaySectionIDsRaw = newValue.map(\.rawValue).sorted() }
    }

    var visibleTodaySections: [TodaySection] {
        todaySectionOrder.filter { hiddenTodaySections.contains($0) == false }
    }

    func isTodaySectionHidden(_ section: TodaySection) -> Bool {
        hiddenTodaySections.contains(section)
    }

    func setTodaySection(_ section: TodaySection, hidden: Bool) {
        var hiddenSections = hiddenTodaySections

        if hidden {
            hiddenSections.insert(section)
        } else {
            hiddenSections.remove(section)
        }

        hiddenTodaySections = hiddenSections
    }
}
