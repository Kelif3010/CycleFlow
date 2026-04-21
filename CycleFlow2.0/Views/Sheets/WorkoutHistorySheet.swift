import SwiftUI
import SwiftData

struct WorkoutHistorySheet: View {
    var lastCycleStart: Date

    @Environment(\.dismiss) private var dismiss
    @Query(sort: \WorkoutEntry.date, order: .reverse) private var allWorkouts: [WorkoutEntry]
    @State private var selectedPhase: CyclePhase? = nil

    // MARK: - Computed

    private var cycleWorkoutCount: Int {
        allWorkouts.filter { $0.date >= lastCycleStart }.count
    }

    private var totalMinutesAll: Int {
        Int((allWorkouts.reduce(0.0) { $0 + $1.durationSeconds } / 60).rounded())
    }

    private var totalHoursFormatted: String {
        let h = totalMinutesAll / 60
        let m = totalMinutesAll % 60
        if h > 0 && m > 0 { return "\(h) Std. \(m) min" }
        if h > 0 { return "\(h) Std." }
        return "\(m) min"
    }

    private var filtered: [WorkoutEntry] {
        guard let phase = selectedPhase else { return allWorkouts }
        return allWorkouts.filter { $0.phase == phase }
    }

    private var groupedByDay: [(label: String, key: Date, workouts: [WorkoutEntry])] {
        let cal = Calendar.current
        let grouped = Dictionary(grouping: filtered) { workout in
            cal.startOfDay(for: workout.date)
        }
        return grouped
            .sorted { $0.key > $1.key }
            .map { (label: dayLabel(for: $0.key), key: $0.key, workouts: $0.value.sorted { $0.date > $1.date }) }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    summaryCard
                        .padding(.top, 4)

                    if allWorkouts.count >= 3 {
                        HStack(spacing: 0) {
                            Label("\(allWorkouts.count) \(allWorkouts.count == 1 ? String(localized: "workoutHistory.summary.singular", defaultValue: "Workout") : String(localized: "workoutHistory.summary.plural", defaultValue: "Workouts"))", systemImage: "figure.run")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.secondary)
                            Text("  ·  \(totalHoursFormatted) \(String(localized: "workoutHistory.stats.total", defaultValue: "gesamt"))")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        .padding(.horizontal, 4)
                    }

                    if filtered.isEmpty {
                        emptyState
                    } else {
                        workoutList
                    }
                }
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.bottom, 40)
            }
            .background(AppDesign.Palette.screenBackground)
            .scrollEdgeEffectStyle(.soft, for: .top)
            .navigationTitle(String(localized: "workoutHistory.title", defaultValue: "Alle Aktivitäten"))
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    filterButton
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "sheet.log.cancel", defaultValue: "Fertig")) {
                        dismiss()
                    }
                }
            }
        }
    }

    // MARK: - Summary Card

    private var summaryCard: some View {
        HStack(alignment: .center, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "workoutHistory.summary.label", defaultValue: "Aktueller Zyklus"))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(1.2)

                HStack(alignment: .lastTextBaseline, spacing: 6) {
                    Text("\(cycleWorkoutCount)")
                        .font(.system(size: 50, weight: .black, design: .rounded))
                        .contentTransition(.numericText())
                    Text(cycleWorkoutCount == 1
                         ? String(localized: "workoutHistory.summary.singular", defaultValue: "Workout")
                         : String(localized: "workoutHistory.summary.plural", defaultValue: "Workouts"))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                Text(cycleWorkoutCount == 0
                     ? String(localized: "workoutHistory.summary.empty", defaultValue: "Noch keine Aktivitäten in diesem Zyklus.")
                     : String(localized: "workoutHistory.summary.body", defaultValue: "Einheiten seit Zyklusstart."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 12)

            Image(systemName: "figure.run.circle.fill")
                .font(.system(size: 60))
                .foregroundStyle(.tertiary)
        }
        .padding(24)
        .glassStyle(cornerRadius: AppDesign.Radius.card)
    }

    // MARK: - Filter Button

    private var filterButton: some View {
        Menu {
            Button {
                withAnimation(.spring(duration: 0.22)) { selectedPhase = nil }
            } label: {
                Label(
                    String(localized: "workoutHistory.filter.all", defaultValue: "Alle Phasen"),
                    systemImage: selectedPhase == nil ? "checkmark" : ""
                )
            }
            Divider()
            ForEach(CyclePhase.allCases) { phase in
                Button {
                    withAnimation(.spring(duration: 0.22)) { selectedPhase = phase }
                } label: {
                    Label(
                        phase.localizedName,
                        systemImage: selectedPhase == phase ? "checkmark" : ""
                    )
                }
            }
        } label: {
            Image(systemName: selectedPhase != nil
                  ? "line.3.horizontal.decrease.circle.fill"
                  : "line.3.horizontal.decrease.circle")
                .font(.title3)
                .foregroundStyle(selectedPhase?.accentColor ?? .secondary)
                .symbolEffect(.bounce, value: selectedPhase)
        }
    }

    // MARK: - Workout List

    private var workoutList: some View {
        VStack(alignment: .leading, spacing: 28) {
            ForEach(groupedByDay, id: \.key) { group in
                VStack(alignment: .leading, spacing: 10) {
                    dateDivider(label: group.label)
                    ForEach(group.workouts) { workout in
                        WorkoutHistoryRow(workout: workout)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func dateDivider(label: String) -> some View {
        HStack(spacing: 10) {
            Rectangle()
                .fill(Color.primary.opacity(0.07))
                .frame(height: 1)
            Text(label)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(1.4)
                .fixedSize()
            Rectangle()
                .fill(Color.primary.opacity(0.07))
                .frame(height: 1)
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "figure.run.circle")
                .font(.system(size: 48))
                .foregroundStyle(.tertiary)
            Text(String(localized: "workoutHistory.empty.title", defaultValue: "Keine Aktivitäten"))
                .font(.headline)
            if selectedPhase != nil {
                Text(String(localized: "workoutHistory.empty.filtered", defaultValue: "Für diese Phase wurden bisher keine Trainings geloggt."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }

    // MARK: - Helpers

    private func dayLabel(for date: Date) -> String {
        let cal = Calendar.current
        let fmt = DateFormatter()
        fmt.locale = Locale.current
        fmt.dateFormat = "d. MMMM"
        let dayPart = fmt.string(from: date)
        if cal.isDateInToday(date) {
            return "Heute, \(dayPart)"
        } else if cal.isDateInYesterday(date) {
            return "Gestern, \(dayPart)"
        }
        return dayPart
    }
}

// MARK: - Row

private struct WorkoutHistoryRow: View {
    let workout: WorkoutEntry

    private var durationMinutes: Int { Int(workout.durationSeconds / 60) }

    var body: some View {
        HStack(spacing: 14) {
            // Phase-farbiges Icon
            ZStack {
                Circle()
                    .fill(workout.phase.accentColor.opacity(0.16))
                    .frame(width: 54, height: 54)
                Image(systemName: workout.sfSymbol)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(workout.phase.accentColor)
            }

            // Name + Metadaten
            VStack(alignment: .leading, spacing: 5) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(workout.displayName)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    if workout.isPR {
                        Text("PR")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(workout.phase.accentColor, in: Capsule())
                    }
                    Spacer(minLength: 0)
                    PhaseBadge(phase: workout.phase)
                }

                HStack(spacing: 12) {
                    if durationMinutes > 0 {
                        Label("\(durationMinutes) Min", systemImage: "clock")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if let rpe = workout.rpe {
                        Label("RPE \(rpe)", systemImage: "bolt.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(16)
        .background(AppDesign.Palette.cardBackground,
                    in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.04), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(workout.displayName), \(durationMinutes) Minuten, \(workout.phase.localizedName)")
    }
}
