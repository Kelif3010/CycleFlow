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
    var energyLevel: Int = 3
    var motivationLevel: Int = 2
    var hasPain: Bool = false
    var note: String = ""

    private let suiteName = "group.Ken.CycleFlow"
    private let keyPrefix = "morning_checkin_"

    private var todayKey: String {
        keyPrefix + Self.dateKey(for: .now)
    }

    // MARK: - Save

    func save() {
        let data = MorningCheckinData(
            energyLevel: energyLevel,
            motivationLevel: motivationLevel,
            hasPain: hasPain,
            note: note
        )
        guard let encoded = try? JSONEncoder().encode(data),
              let defaults = UserDefaults(suiteName: suiteName) else { return }
        defaults.set(encoded, forKey: todayKey)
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
}
