import Foundation
import Observation

// MARK: - Data Model

struct MorningCheckinData: Codable {
    /// Subjective energy level: 1 (exhausted) … 5 (energized)
    var energyLevel: Int
    /// Motivation: 1 = low, 2 = medium, 3 = high
    var motivationLevel: Int
    var hasPain: Bool
    var note: String
    var painLevel: Int
    var sleepQuality: Int
    var mood: Mood?
    var stressLevel: Int
    var readiness: ConfidenceLevel?
    var symptoms: Set<Symptom>

    init(
        energyLevel: Int,
        motivationLevel: Int,
        hasPain: Bool,
        note: String,
        painLevel: Int = 0,
        sleepQuality: Int = 3,
        mood: Mood? = nil,
        stressLevel: Int = 3,
        readiness: ConfidenceLevel? = nil,
        symptoms: Set<Symptom> = []
    ) {
        self.energyLevel = energyLevel
        self.motivationLevel = motivationLevel
        self.hasPain = hasPain
        self.note = note
        self.painLevel = painLevel
        self.sleepQuality = sleepQuality
        self.mood = mood
        self.stressLevel = stressLevel
        self.readiness = readiness
        self.symptoms = symptoms
    }

    private enum CodingKeys: String, CodingKey {
        case energyLevel
        case motivationLevel
        case hasPain
        case note
        case painLevel
        case sleepQuality
        case mood
        case stressLevel
        case readiness
        case symptoms
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        energyLevel = try container.decodeIfPresent(Int.self, forKey: .energyLevel) ?? 3
        motivationLevel = try container.decodeIfPresent(Int.self, forKey: .motivationLevel) ?? 2
        hasPain = try container.decodeIfPresent(Bool.self, forKey: .hasPain) ?? false
        note = try container.decodeIfPresent(String.self, forKey: .note) ?? ""
        painLevel = try container.decodeIfPresent(Int.self, forKey: .painLevel) ?? (hasPain ? 3 : 0)
        sleepQuality = try container.decodeIfPresent(Int.self, forKey: .sleepQuality) ?? 3
        mood = try container.decodeIfPresent(Mood.self, forKey: .mood)
        stressLevel = try container.decodeIfPresent(Int.self, forKey: .stressLevel) ?? 3
        readiness = try container.decodeIfPresent(ConfidenceLevel.self, forKey: .readiness)
            ?? Self.readiness(for: motivationLevel)
        symptoms = Set(try container.decodeIfPresent([Symptom].self, forKey: .symptoms) ?? [])
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(energyLevel, forKey: .energyLevel)
        try container.encode(motivationLevel, forKey: .motivationLevel)
        try container.encode(hasPain, forKey: .hasPain)
        try container.encode(note, forKey: .note)
        try container.encode(painLevel, forKey: .painLevel)
        try container.encode(sleepQuality, forKey: .sleepQuality)
        try container.encodeIfPresent(mood, forKey: .mood)
        try container.encode(stressLevel, forKey: .stressLevel)
        try container.encodeIfPresent(readiness, forKey: .readiness)
        try container.encode(Array(symptoms), forKey: .symptoms)
    }

    private static func readiness(for motivationLevel: Int) -> ConfidenceLevel {
        switch motivationLevel {
        case 1: return .low
        case 3: return .high
        default: return .medium
        }
    }

    /// Decision influence: −2 … +2, applied additively in makeDailyDecision()
    var decisionScore: Int {
        var s = 0
        switch energyLevel {
        case 1: s -= 2
        case 2: s -= 1
        case 4: s += 1
        case 5: s += 2
        default: break
        }
        switch motivationLevel {
        case 1: s -= 1
        case 3: s += 1
        default: break
        }
        if hasPain { s -= 1 }
        return max(-2, min(2, s))
    }
}

// MARK: - ViewModel

@MainActor
@Observable
final class MorningCheckinViewModel {
    struct CheckinRecord: Identifiable {
        let date: Date
        let data: MorningCheckinData

        var id: Date { date }
    }

    var energyLevel: Int = 3
    var motivationLevel: Int = 2
    var painLevel: Int = 0
    var sleepQuality: Int = 3
    var selectedMood: Mood?
    var stressLevel: Int = 3
    var readinessLevel: ConfidenceLevel = .medium
    var note: String = ""
    var selectedSymptoms: Set<Symptom> = []

    private let suiteName = "group.Ken.CycleFlow"
    private let keyPrefix = "morning_checkin_"
    private let targetDate: Date

    private var targetKey: String {
        keyPrefix + Self.dateKey(for: targetDate)
    }

    // Existing init — always uses today
    init() {
        self.targetDate = Date()
        guard let data = Self.todaysData() else { return }
        energyLevel = data.energyLevel
        motivationLevel = data.motivationLevel
        painLevel = data.painLevel
        sleepQuality = data.sleepQuality
        selectedMood = data.mood
        stressLevel = data.stressLevel
        readinessLevel = data.readiness ?? Self.readinessLevel(for: data.motivationLevel)
        note = data.note
        selectedSymptoms = data.symptoms
    }

    // Init for a specific past date (retroactive check-in)
    init(date: Date) {
        self.targetDate = Calendar.current.startOfDay(for: date)
        let key = keyPrefix + Self.dateKey(for: date)
        guard let defaults = UserDefaults(suiteName: "group.Ken.CycleFlow"),
              let stored = defaults.data(forKey: key),
              let data = try? JSONDecoder().decode(MorningCheckinData.self, from: stored) else { return }
        energyLevel = data.energyLevel
        motivationLevel = data.motivationLevel
        painLevel = data.painLevel
        sleepQuality = data.sleepQuality
        selectedMood = data.mood
        stressLevel = data.stressLevel
        readinessLevel = data.readiness ?? Self.readinessLevel(for: data.motivationLevel)
        note = data.note
        selectedSymptoms = data.symptoms
    }

    // MARK: - Save

    func save() {
        motivationLevel = Self.motivationLevel(for: readinessLevel)
        let data = MorningCheckinData(
            energyLevel: energyLevel,
            motivationLevel: motivationLevel,
            hasPain: painLevel > 0,
            note: note,
            painLevel: painLevel,
            sleepQuality: sleepQuality,
            mood: selectedMood,
            stressLevel: stressLevel,
            readiness: readinessLevel,
            symptoms: selectedSymptoms
        )
        guard let encoded = try? JSONEncoder().encode(data),
              let defaults = UserDefaults(suiteName: suiteName) else { return }
        defaults.set(encoded, forKey: targetKey)
    }

    // MARK: - Static Queries

    static func todaysData() -> MorningCheckinData? {
        let key = "morning_checkin_" + dateKey(for: .now)
        guard let defaults = UserDefaults(suiteName: "group.Ken.CycleFlow"),
              let stored = defaults.data(forKey: key),
              let data = try? JSONDecoder().decode(MorningCheckinData.self, from: stored) else {
            return nil
        }
        return data
    }

    static func storedRecords(limit: Int? = nil) -> [CheckinRecord] {
        guard let defaults = UserDefaults(suiteName: "group.Ken.CycleFlow") else {
            return []
        }

        let records = defaults.dictionaryRepresentation().compactMap { key, value -> CheckinRecord? in
            guard key.hasPrefix("morning_checkin_"),
                  let stored = value as? Data,
                  let data = try? JSONDecoder().decode(MorningCheckinData.self, from: stored),
                  let date = date(fromStorageKey: key) else {
                return nil
            }

            return CheckinRecord(date: date, data: data)
        }
        .sorted { $0.date > $1.date }

        if let limit {
            return Array(records.prefix(limit))
        }

        return records
    }

    static func shouldShowCheckin() -> Bool {
        todaysData() == nil
    }

    // MARK: - Helpers

    private static func dateKey(for date: Date) -> String {
        let day = Calendar.current.startOfDay(for: date)
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: day)
    }

    private static func date(fromStorageKey key: String) -> Date? {
        let prefix = "morning_checkin_"
        guard key.hasPrefix(prefix) else {
            return nil
        }

        let rawDate = String(key.dropFirst(prefix.count))
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: rawDate).map { Calendar.current.startOfDay(for: $0) }
    }

    private static func motivationLevel(for readiness: ConfidenceLevel) -> Int {
        switch readiness {
        case .low: return 1
        case .medium: return 2
        case .high: return 3
        }
    }

    private static func readinessLevel(for motivationLevel: Int) -> ConfidenceLevel {
        switch motivationLevel {
        case 1: return .low
        case 3: return .high
        default: return .medium
        }
    }
}
