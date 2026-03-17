import Foundation
import SwiftData

@Model
final class CycleRecord {
    var id: UUID = UUID()
    var startDate: Date = Date()
    var endDate: Date? = nil
    var calculatedLength: Int? = nil
    var periodDuration: Int = 5
    var source: String = "manual"

    init(
        id: UUID = UUID(),
        startDate: Date = Date(),
        endDate: Date? = nil,
        calculatedLength: Int? = nil,
        periodDuration: Int = 5,
        source: String = "manual"
    ) {
        self.id = id
        self.startDate = startDate
        self.endDate = endDate
        self.calculatedLength = calculatedLength
        self.periodDuration = periodDuration
        self.source = source
    }
}
