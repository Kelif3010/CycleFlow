import SwiftUI

// MARK: - Heatmap View

struct WorkoutHeatmapView: View {
    let workouts: [WorkoutEntry]
    let weeksToShow: Int

    @State private var selectedWeekIndex: Int? = nil

    private let cellSize: CGFloat = 14
    private let cellSpacing: CGFloat = 3

    // Build a [weekIndex][dayIndex(0=Mon)] lookup of workouts
    private var grid: [[WorkoutEntry]] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        // Start from Monday of the earliest week
        let weekdayOffset = (cal.component(.weekday, from: today) + 5) % 7 // 0=Mon
        guard let startOfThisWeek = cal.date(byAdding: .day, value: -weekdayOffset, to: today),
              let gridStart = cal.date(byAdding: .weekOfYear, value: -(weeksToShow - 1), to: startOfThisWeek) else {
            return []
        }

        var result: [[WorkoutEntry]] = Array(repeating: Array(repeating: WorkoutEntry(date: Date(), workoutType: ""), count: 7), count: weeksToShow)

        for weekIdx in 0..<weeksToShow {
            for dayIdx in 0..<7 {
                guard let cellDate = cal.date(byAdding: .day, value: weekIdx * 7 + dayIdx, to: gridStart) else { continue }
                // placeholder — not used for actual data
                _ = cellDate
            }
        }

        // Build day → workouts map
        var dayMap: [Date: [WorkoutEntry]] = [:]
        for workout in workouts {
            let d = cal.startOfDay(for: workout.date)
            dayMap[d, default: []].append(workout)
        }

        var cells: [[HeatmapCell]] = []
        for weekIdx in 0..<weeksToShow {
            var week: [HeatmapCell] = []
            for dayIdx in 0..<7 {
                guard let cellDate = cal.date(byAdding: .day, value: weekIdx * 7 + dayIdx, to: gridStart) else {
                    week.append(HeatmapCell(date: Date(), workouts: []))
                    continue
                }
                let dayWorkouts = dayMap[cellDate] ?? []
                week.append(HeatmapCell(date: cellDate, workouts: dayWorkouts))
            }
            cells.append(week)
        }
        _cells = cells
        return result
    }

    // Actual cells with date + workouts
    @State private var _cells: [[HeatmapCell]] = []

    private func buildCells() -> [[HeatmapCell]] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let weekdayOffset = (cal.component(.weekday, from: today) + 5) % 7
        guard let startOfThisWeek = cal.date(byAdding: .day, value: -weekdayOffset, to: today),
              let gridStart = cal.date(byAdding: .weekOfYear, value: -(weeksToShow - 1), to: startOfThisWeek) else {
            return []
        }

        var dayMap: [Date: [WorkoutEntry]] = [:]
        for workout in workouts {
            let d = cal.startOfDay(for: workout.date)
            dayMap[d, default: []].append(workout)
        }

        var cells: [[HeatmapCell]] = []
        for weekIdx in 0..<weeksToShow {
            var week: [HeatmapCell] = []
            for dayIdx in 0..<7 {
                let cellDate = cal.date(byAdding: .day, value: weekIdx * 7 + dayIdx, to: gridStart) ?? today
                let dayWorkouts = dayMap[cellDate] ?? []
                week.append(HeatmapCell(date: cellDate, workouts: dayWorkouts))
            }
            cells.append(week)
        }
        return cells
    }

    var body: some View {
        let cells = buildCells()
        let today = Calendar.current.startOfDay(for: Date())

        VStack(alignment: .leading, spacing: 6) {
            // Weekday labels
            HStack(spacing: cellSpacing) {
                ForEach(["Mo", "Di", "Mi", "Do", "Fr", "Sa", "So"], id: \.self) { label in
                    Text(label)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                        .frame(width: cellSize, alignment: .center)
                }
            }

            // Grid
            HStack(alignment: .top, spacing: cellSpacing) {
                ForEach(Array(cells.enumerated()), id: \.offset) { weekIdx, week in
                    Button {
                        withAnimation(.spring(duration: 0.2)) {
                            selectedWeekIndex = selectedWeekIndex == weekIdx ? nil : weekIdx
                        }
                    } label: {
                        VStack(spacing: cellSpacing) {
                            ForEach(Array(week.enumerated()), id: \.offset) { _, cell in
                                let isFuture = cell.date > today
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .fill(isFuture ? Color.primary.opacity(0.04) : cellColor(cell))
                                    .frame(width: cellSize, height: cellSize)
                                    .opacity(isFuture ? 0.4 : 1.0)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(week.first.map {
                        "Woche vom \($0.date.formatted(.dateTime.day().month(.abbreviated)))"
                    } ?? "Woche \(weekIdx + 1)")
                    .accessibilityHint("Doppeltippen um Details anzuzeigen")
                }
            }

            // Selected week detail
            if let idx = selectedWeekIndex, idx < cells.count {
                weekDetail(cells[idx])
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    private func weekDetail(_ week: [HeatmapCell]) -> some View {
        let workoutDays = week.filter { !$0.workouts.isEmpty }
        let types = workoutDays.flatMap { $0.workouts.map { $0.workoutType } }
        let mostCommon = types.mostFrequent ?? String(localized: "heatmap.noWorkout", defaultValue: "Kein Training")
        let totalCount = workoutDays.reduce(0) { $0 + $1.workouts.count }

        return HStack(spacing: 12) {
            Image(systemName: totalCount > 0 ? "figure.run" : "moon.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(totalCount > 0 ? Color.orange : .secondary)
            VStack(alignment: .leading, spacing: 2) {
                if totalCount > 0 {
                    Text(String(format: String(localized: "heatmap.weekSummary", defaultValue: "%d Training%@ · %@"), totalCount, totalCount == 1 ? "" : "s", mostCommon))
                        .font(.caption.weight(.semibold))
                } else {
                    Text(String(localized: "heatmap.noWorkoutWeek", defaultValue: "Keine Einheit diese Woche"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                if let first = week.first {
                    Text(first.date.formatted(.dateTime.day().month(.abbreviated)) + " – " + (week.last?.date.formatted(.dateTime.day().month(.abbreviated)) ?? ""))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding(10)
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func cellColor(_ cell: HeatmapCell) -> Color {
        guard !cell.workouts.isEmpty else {
            return Color.primary.opacity(0.07)
        }
        let maxRPE = cell.workouts.compactMap { $0.rpe }.max()
        guard let rpe = maxRPE else {
            // Workout without RPE: medium color
            return Color.orange.opacity(0.35)
        }
        switch rpe {
        case 1...3:  return Color.green.opacity(0.40)
        case 4...6:  return Color.orange.opacity(0.55)
        case 7...8:  return Color.orange.opacity(0.80)
        default:     return Color.red.opacity(0.75)
        }
    }
}

// MARK: - Heatmap Sheet (full 12-week)

struct WorkoutHeatmapSheet: View {
    @Environment(\.dismiss) private var dismiss
    let workouts: [WorkoutEntry]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    legendRow
                    WorkoutHeatmapView(workouts: workouts, weeksToShow: 12)
                        .padding(16)
                        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    statsSection
                    trustFooter
                }
                .padding(AppDesign.Spacing.screenPadding)
                .padding(.bottom, 32)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle(String(localized: "heatmap.title", defaultValue: "Trainingsaktivität"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) { dismiss() }
                }
            }
        }
    }

    private var legendRow: some View {
        HStack(spacing: 16) {
            legendItem(color: Color.primary.opacity(0.07), label: String(localized: "heatmap.legend.none", defaultValue: "Kein Training"))
            legendItem(color: Color.green.opacity(0.40), label: String(localized: "heatmap.legend.light", defaultValue: "Leicht (1–3)"))
            legendItem(color: Color.orange.opacity(0.80), label: String(localized: "heatmap.legend.hard", defaultValue: "Intensiv (7+)"))
        }
    }

    private func legendItem(color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(color)
                .frame(width: 12, height: 12)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var statsSection: some View {
        let total = workouts.count
        let withRPE = workouts.filter { $0.rpe != nil }.count
        let totalMins = Int((workouts.reduce(0.0) { $0 + $1.durationSeconds } / 60).rounded())
        let hours = totalMins / 60
        let mins = totalMins % 60

        return VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "heatmap.stats.title", defaultValue: "Gesamt"))
                .font(.headline.weight(.semibold))

            HStack(spacing: 12) {
                statChip(value: "\(total)", label: "Workouts")
                statChip(value: hours > 0 ? "\(hours)h \(mins)m" : "\(mins)m", label: String(localized: "heatmap.stats.time", defaultValue: "Zeit"))
                statChip(value: "\(withRPE)", label: "mit RPE")
            }
        }
    }

    private func statChip(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var trustFooter: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.shield")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 1)
            Text(String(localized: "heatmap.footer", defaultValue: "Farbintensität basiert auf dem RPE-Wert deiner Trainings. Nur geloggte Einheiten werden angezeigt."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Supporting Types

private struct HeatmapCell {
    let date: Date
    let workouts: [WorkoutEntry]
}

private extension Array where Element: Hashable {
    var mostFrequent: Element? {
        guard !isEmpty else { return nil }
        let counts = reduce(into: [:]) { $0[$1, default: 0] += 1 }
        return counts.max(by: { $0.value < $1.value })?.key
    }
}
