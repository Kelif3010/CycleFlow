import Foundation

struct WeightLogDraft {
    var date: Date = Date()
    var weightText: String = ""
    var note: String = ""

    var parsedWeightKg: Double? {
        let normalized = weightText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")

        guard normalized.isEmpty == false else {
            return nil
        }

        return Double(normalized)
    }
}
