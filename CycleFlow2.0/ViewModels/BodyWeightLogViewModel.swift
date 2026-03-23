import Foundation
import SwiftData
import Observation

@MainActor
@Observable
final class BodyWeightLogViewModel {
    private enum SaveError: LocalizedError {
        case persistenceFailed

        var errorDescription: String? {
            String(
                localized: "body.weight.log.save.failed",
                defaultValue: "Gewicht konnte nicht gespeichert werden. Bitte versuche es erneut."
            )
        }
    }

    private let calculator = CycleCalculator()
    
    var date: Date = Date()
    var weight: Double = 60.0
    var isBloated: Bool = false
    var notes: String = ""
    
    // Berechneter Zyklus-Kontext für die UI
    var currentPhase: CyclePhase?
    var currentCycleDay: Int?
    
    func updateContext(settings: CycleSettings, records: [CycleRecord]) {
        let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
        
        currentCycleDay = calculator.cycleDay(
            from: settings.lastPeriodStartDate,
            cycleLength: cycleLength,
            referenceDate: date
        )
        
        if let day = currentCycleDay {
            currentPhase = calculator.phase(
                cycleDay: day,
                periodDuration: periodDuration,
                cycleLength: cycleLength
            )
        }
    }
    
    // Die wichtigste CLA-Core Funktion: Validierung statt nackter Zahlen
    var phaseContextMessage: String {
        guard let phase = currentPhase else { return "" }
        
        switch phase {
        case .luteal:
            return String(
                localized: "body.weight.context.luteal",
                defaultValue: "In der Lutealphase können Gewichtsschwankungen vorkommen, oft auch durch Wasser. Einzelne Messwerte sind deshalb nur begrenzt aussagekräftig."
            )
        case .menstruation:
            return String(
                localized: "body.weight.context.menstruation",
                defaultValue: "Rund um die Periode kann das Gewicht noch schwanken. Wichtiger als ein einzelner Wert ist der Verlauf über mehrere Tage."
            )
        case .ovulation:
            return String(
                localized: "body.weight.context.ovulation",
                defaultValue: "Auch rund um den Eisprung kann sich dein Körpergefühl verändern. Ein einzelner Messwert bleibt immer nur eine Momentaufnahme."
            )
        case .follicular:
            return String(
                localized: "body.weight.context.follicular",
                defaultValue: "In der Follikelphase empfinden manche Menschen Messungen als stabiler. Beobachte am besten eher Trends als einzelne Werte."
            )
        }
    }
    
    var shouldShowBloatingToggle: Bool {
        return currentPhase == .luteal || currentPhase == .menstruation
    }
    
    func save(modelContext: ModelContext) throws {
        let entry = BodyMetric(
            date: date,
            weight: weight,
            isBloated: isBloated,
            notes: notes.isEmpty ? nil : notes,
            sourceRaw: BodyMetricSource.manual.rawValue,
            phaseRaw: currentPhase?.rawValue,
            cycleDay: currentCycleDay
        )
        
        modelContext.insert(entry)
        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw SaveError.persistenceFailed
        }
    }
}
