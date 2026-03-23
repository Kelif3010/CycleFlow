import Foundation

struct PeriodLogDraft {
    var date: Date = Date()
    var flow: FlowIntensity? = .medium
    var symptoms: Set<Symptom> = []
    var mood: Mood? = nil
    var energyLevel: Int = 3
    var notes: String = ""
}
