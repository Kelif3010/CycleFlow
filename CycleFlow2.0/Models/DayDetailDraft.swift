import Foundation

struct DayDetailDraft: Equatable {
    var flow: FlowIntensity?
    var symptoms: Set<Symptom>
    var mood: Mood?
    var energyLevel: Int?
    var notes: String

    init(
        flow: FlowIntensity? = nil,
        symptoms: Set<Symptom> = [],
        mood: Mood? = nil,
        energyLevel: Int? = nil,
        notes: String = ""
    ) {
        self.flow = flow
        self.symptoms = symptoms
        self.mood = mood
        self.energyLevel = energyLevel
        self.notes = notes
    }

    init(entry: CycleEntry?) {
        flow = entry?.flow
        symptoms = Set(entry?.symptoms ?? [])
        mood = entry?.mood
        energyLevel = entry?.energyLevel
        notes = entry?.notes ?? ""
    }

    init(periodLogDraft: PeriodLogDraft) {
        flow = periodLogDraft.flow
        symptoms = periodLogDraft.symptoms
        mood = periodLogDraft.mood
        energyLevel = periodLogDraft.energyLevel
        notes = periodLogDraft.notes
    }

    var trimmedNotes: String {
        notes.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var hasContent: Bool {
        flow != nil ||
        symptoms.isEmpty == false ||
        mood != nil ||
        energyLevel != nil ||
        trimmedNotes.isEmpty == false
    }

    func periodLogDraft(on date: Date) -> PeriodLogDraft {
        PeriodLogDraft(
            date: date,
            flow: flow,
            symptoms: symptoms,
            mood: mood,
            energyLevel: energyLevel ?? 3,
            notes: trimmedNotes
        )
    }

    func apply(to entry: CycleEntry) {
        entry.flow = flow
        entry.symptoms = Symptom.allCases.filter { symptoms.contains($0) }
        entry.mood = mood
        entry.energyLevel = energyLevel
        entry.notes = trimmedNotes.isEmpty ? nil : trimmedNotes
    }
}
