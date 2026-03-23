import Foundation

struct WidgetDataManager {
    static let shared = WidgetDataManager()
    static let suiteName = "group.Ken.CycleFlow"

    struct Snapshot {
        let phase: CyclePhase
        let cycleDay: Int
        let trainingFocus: String
    }

    private enum Keys {
        static let currentPhase = "currentPhase"
        static let cycleDay = "cycleDay"
        static let trainingFocus = "trainingFocus"
    }

    private var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: Self.suiteName)
    }

    func currentSnapshot() -> Snapshot? {
        guard let defaults = sharedDefaults,
              let phaseRaw = defaults.string(forKey: Keys.currentPhase),
              let phase = CyclePhase(rawValue: phaseRaw),
              let trainingFocus = defaults.string(forKey: Keys.trainingFocus),
              trainingFocus.isEmpty == false else {
            return nil
        }

        let cycleDay = defaults.object(forKey: Keys.cycleDay) as? Int ?? 1
        return Snapshot(
            phase: phase,
            cycleDay: cycleDay,
            trainingFocus: trainingFocus
        )
    }
    
    @discardableResult
    func updateWidgetData(phase: CyclePhase, cycleDay: Int, trainingFocus: String) -> Bool {
        guard let defaults = sharedDefaults else {
            PredictionDebug.event(
                "widget.data.defaultsUnavailable",
                metadata: [
                    "suiteName": Self.suiteName,
                ],
                logger: PredictionLog.performance,
                level: .error
            )
            return false
        }

        let currentPhase = defaults.string(forKey: Keys.currentPhase)
        let currentCycleDay = defaults.object(forKey: Keys.cycleDay) as? Int
        let currentTrainingFocus = defaults.string(forKey: Keys.trainingFocus)
        let didChange =
            currentPhase != phase.rawValue ||
            currentCycleDay != cycleDay ||
            currentTrainingFocus != trainingFocus

        guard didChange else {
            PredictionDebug.counter("WidgetDataManager.update.skipped")
            return false
        }

        defaults.set(phase.rawValue, forKey: Keys.currentPhase)
        defaults.set(cycleDay, forKey: Keys.cycleDay)
        defaults.set(trainingFocus, forKey: Keys.trainingFocus)
        PredictionDebug.event(
            "widget.data.updated",
            metadata: [
                "phase": phase.rawValue,
                "cycleDay": "\(cycleDay)",
                "focus": trainingFocus,
            ],
            logger: PredictionLog.performance
        )
        return true
    }
}
