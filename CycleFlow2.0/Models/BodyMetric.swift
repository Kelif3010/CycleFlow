import Foundation
import SwiftData

@Model
final class BodyMetric {
    var id: UUID = UUID()
    var date: Date = Date()
    var weight: Double? = nil           // in kg
    var isBloated: Bool = false         // Link zu Wassereinlagerungen
    var notes: String? = nil
    var healthKitUUID: String? = nil
    var sourceRaw: String? = nil
    
    // Cycle Context Snapshot (um den Kontext zum Zeitpunkt der Messung festzuhalten)
    var phaseRaw: String? = nil
    var cycleDay: Int? = nil

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        weight: Double? = nil,
        isBloated: Bool = false,
        notes: String? = nil,
        healthKitUUID: String? = nil,
        sourceRaw: String? = nil,
        phaseRaw: String? = nil,
        cycleDay: Int? = nil
    ) {
        self.id = id
        self.date = date
        self.weight = weight
        self.isBloated = isBloated
        self.notes = notes
        self.healthKitUUID = healthKitUUID
        self.sourceRaw = sourceRaw
        self.phaseRaw = phaseRaw
        self.cycleDay = cycleDay
    }
    
    var phase: CyclePhase? {
        get { phaseRaw.flatMap(CyclePhase.init) }
        set { phaseRaw = newValue?.rawValue }
    }

    var source: BodyMetricSource {
        get {
            if let sourceRaw, let source = BodyMetricSource(rawValue: sourceRaw) {
                return source
            }

            return healthKitUUID == nil ? .manual : .appleHealth
        }
        set {
            sourceRaw = newValue.rawValue
        }
    }
}
