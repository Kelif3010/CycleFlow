import Foundation
import SwiftData

@Model
final class WeightEntry {
    var id: UUID = UUID()
    var date: Date = Date()
    var weightKg: Double = 0
    var cycleDay: Int = 0
    var phaseRaw: String = CyclePhase.follicular.rawValue
    var sourceRaw: String = WeightSource.manual.rawValue
    var healthKitUUID: String? = nil
    var note: String? = nil
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        weightKg: Double,
        cycleDay: Int = 0,
        phaseRaw: String = CyclePhase.follicular.rawValue,
        sourceRaw: String = WeightSource.manual.rawValue,
        healthKitUUID: String? = nil,
        note: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.date = date
        self.weightKg = weightKg
        self.cycleDay = cycleDay
        self.phaseRaw = phaseRaw
        self.sourceRaw = sourceRaw
        self.healthKitUUID = healthKitUUID
        self.note = note
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var phase: CyclePhase {
        get { CyclePhase(rawValue: phaseRaw) ?? .follicular }
        set { phaseRaw = newValue.rawValue }
    }

    var source: WeightSource {
        get { WeightSource(rawValue: sourceRaw) ?? .manual }
        set { sourceRaw = newValue.rawValue }
    }
}
