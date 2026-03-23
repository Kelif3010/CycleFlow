import SwiftUI
import SwiftData

/// Minimales Enrichment-Sheet das erscheint wenn ein neues HealthKit-Workout erkannt wird.
/// Erlaubt RPE, Körpergefühl und PR-Flag nachzutragen ohne das Workout neu zu loggen.
struct WorkoutCompletionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let pending: HealthKitManager.PendingWorkoutEnrichment
    /// Bereits importierte Workouts — zum Finden des bestehenden Eintrags via healthKitUUID
    let existingWorkouts: [WorkoutEntry]
    let settings: CycleSettings
    let records: [CycleRecord]

    @State private var rpe: Int
    @State private var feel: WorkoutFeel = .normal
    @State private var isPR: Bool = false
    @State private var isSaving = false

    init(
        pending: HealthKitManager.PendingWorkoutEnrichment,
        existingWorkouts: [WorkoutEntry],
        settings: CycleSettings,
        records: [CycleRecord]
    ) {
        self.pending = pending
        self.existingWorkouts = existingWorkouts
        self.settings = settings
        self.records = records
        // Prefill RPE from HK workoutEffortScore, fallback to 5
        _rpe = State(initialValue: pending.suggestedRPE ?? 5)
    }

    var body: some View {
        SheetContainer(
            title: String(localized: "workout.completion.title", defaultValue: "Training abgeschlossen"),
            subtitle: String(localized: "workout.completion.subtitle", defaultValue: "Wie war's?"),
            actionButtonTitle: String(localized: "workout.completion.save", defaultValue: "Speichern"),
            isActionDisabled: isSaving,
            onAction: {
                isSaving = true
                defer { isSaving = false }
                saveEnrichment()
                dismiss()
            },
            onCancel: {
                dismiss()
            }
        ) {
            // Workout Info (read-only)
            PremiumSection {
                HStack(spacing: 16) {
                    Image(systemName: "dumbbell.fill")
                        .font(.title2)
                        .foregroundStyle(.blue)
                        .frame(width: 32)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(pending.workoutType)
                            .font(.headline)

                        HStack(spacing: 12) {
                            Label(formatDuration(pending.durationSeconds), systemImage: "clock")
                            if let kcal = pending.activeEnergyKcal {
                                Label("\(Int(kcal)) kcal", systemImage: "flame.fill")
                                    .foregroundStyle(.orange)
                            }
                        }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Text(pending.date.formatted(date: .abbreviated, time: .omitted))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 4)
            }

            // RPE
            PremiumSection(String(localized: "workout.log.rpe.title")) {
                VStack(spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(rpe)")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundStyle(rpeColor(rpe))
                            .contentTransition(.numericText())
                        Text("/ 10")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                        Spacer()
                        if pending.suggestedRPE != nil {
                            Label(
                                String(localized: "workout.completion.hkSuggested", defaultValue: "Von Apple Health"),
                                systemImage: "heart.fill"
                            )
                            .font(.caption)
                            .foregroundStyle(.pink)
                        }
                    }

                    Slider(value: Binding(
                        get: { Double(rpe) },
                        set: { rpe = Int($0.rounded()) }
                    ), in: 1...10, step: 1)
                    .tint(rpeColor(rpe))
                }
            }

            // Körpergefühl
            PremiumSection(String(localized: "workout.log.feel.title")) {
                HStack(spacing: 8) {
                    ForEach(WorkoutFeel.allCases) { f in
                        SelectionChip(
                            title: f.localizedName,
                            isSelected: feel == f,
                            color: .purple
                        ) {
                            feel = f
                        }
                    }
                }
            }

            // PR Toggle
            PremiumSection {
                Toggle(isOn: $isPR) {
                    HStack {
                        Image(systemName: "trophy.fill")
                            .foregroundStyle(isPR ? .yellow : .secondary)
                            .font(.title3)
                        Text(String(localized: "workout.log.pr.label"))
                            .font(.headline)
                    }
                }
                .tint(.yellow)
            }
        }
    }

    // MARK: - Save

    private func saveEnrichment() {
        let uuidString = pending.id.uuidString

        if let existing = existingWorkouts.first(where: { $0.healthKitUUID == uuidString }) {
            // Enrich existing imported WorkoutEntry
            existing.rpe = rpe
            existing.feelRaw = feel.rawValue
            existing.isPR = isPR
            try? modelContext.save()
        } else {
            // WorkoutEntry not yet imported — create it now
            let calculator = CycleCalculator()
            let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
            let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
            let cycleDay = calculator.cycleDay(
                from: settings.lastPeriodStartDate,
                cycleLength: cycleLength,
                referenceDate: pending.date
            )
            let phase = calculator.phase(
                cycleDay: cycleDay,
                periodDuration: periodDuration,
                cycleLength: cycleLength
            )
            let entry = WorkoutEntry(
                date: pending.date,
                workoutType: pending.workoutType,
                durationSeconds: pending.durationSeconds,
                activeEnergyKcal: pending.activeEnergyKcal,
                cycleDay: cycleDay,
                phaseRaw: phase.rawValue,
                healthKitUUID: uuidString,
                rpe: rpe,
                isPR: isPR,
                feelRaw: feel.rawValue
            )
            modelContext.insert(entry)
            try? modelContext.save()
        }
    }

    // MARK: - Helpers

    private func formatDuration(_ seconds: Double) -> String {
        let minutes = Int(seconds / 60)
        if minutes >= 60 {
            return "\(minutes / 60)h \(minutes % 60)min"
        }
        return "\(minutes) min"
    }

    private func rpeColor(_ value: Int) -> Color {
        switch value {
        case 1...4: return .green
        case 5...7: return .orange
        case 8...10: return .red
        default: return .blue
        }
    }
}
