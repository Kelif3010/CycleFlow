import Foundation
import SwiftData

@Model
final class CycleEntry {
    var id: UUID = UUID()
    var date: Date = Date()
    var flowRaw: String? = nil
    var symptomsRaw: [String] = []
    var moodRaw: String? = nil
    var energyLevel: Int? = nil
    var notes: String? = nil
    var createdAt: Date = Date()
    var updatedAt: Date = Date()

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        flowRaw: String? = nil,
        symptomsRaw: [String] = [],
        moodRaw: String? = nil,
        energyLevel: Int? = nil,
        notes: String? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.date = date
        self.flowRaw = flowRaw
        self.symptomsRaw = symptomsRaw
        self.moodRaw = moodRaw
        self.energyLevel = energyLevel
        self.notes = notes
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var flow: FlowIntensity? {
        get { flowRaw.flatMap { FlowIntensity(rawValue: $0) } }
        set { flowRaw = newValue?.rawValue }
    }

    var symptoms: [Symptom] {
        get { symptomsRaw.compactMap { Symptom(rawValue: $0) } }
        set { symptomsRaw = newValue.map(\.rawValue) }
    }

    var mood: Mood? {
        get { moodRaw.flatMap { Mood(rawValue: $0) } }
        set { moodRaw = newValue?.rawValue }
    }

    var countsAsPeriodFlow: Bool {
        guard let flow else {
            return false
        }

        return flow != .spotting
    }

    var predictionStateSignature: String {
        [
            id.uuidString,
            "\(Calendar.current.startOfDay(for: date).timeIntervalSinceReferenceDate)",
            flowRaw ?? "",
            "\(updatedAt.timeIntervalSinceReferenceDate)",
            notes ?? "",
        ].joined(separator: "|")
    }
}
