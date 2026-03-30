import SwiftUI
import SwiftData

struct PerformanceProfilSheet: View {

    @Environment(\.dismiss) private var dismiss
    @Query(sort: \WorkoutEntry.date, order: .reverse) private var allWorkouts: [WorkoutEntry]

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ZStack {
                AppDesign.Palette.screenBackground
                    .ignoresSafeArea()

                if allWorkouts.isEmpty {
                    ContentUnavailableView(
                        String(localized: "performance.empty.title", defaultValue: "Noch keine Trainings"),
                        systemImage: "figure.run.circle",
                        description: Text(String(localized: "performance.empty.description", defaultValue: "Logge deine ersten Workouts um dein Performance-Profil zu sehen."))
                    )
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 24) {
                            PerformanceHeroSection(allWorkouts: allWorkouts)
                            BarChartSection(allWorkouts: allWorkouts)
                            FeaturedPRCardSection(allWorkouts: allWorkouts)
                            RPESection(allWorkouts: allWorkouts)
                            InfoCard()
                        }
                        .padding(.horizontal, AppDesign.Spacing.screenPadding)
                        .padding(.bottom, 32)
                    }
                }
            }
            .navigationTitle(String(localized: "performance.title", defaultValue: "Performance-Profil"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) { dismiss() }
                        .fontWeight(.semibold)
                        .foregroundStyle(CyclePhase.ovulation.accentColor)
                }
            }
        }
    }
}

// MARK: - Workout Classification Helpers

private func isKraft(_ w: WorkoutEntry) -> Bool {
    let t = w.workoutType.lowercased()
    return t.contains("kraft") || t.contains("weight") || t.contains("lift") ||
           t.contains("deadlift") || t.contains("bench") || t.contains("squat") ||
           t.contains("hiit") || t.contains("gym")
}

private func isAusdauer(_ w: WorkoutEntry) -> Bool {
    let t = w.workoutType.lowercased()
    return t.contains("lauf") || t.contains("run") || t.contains("rad") ||
           t.contains("bike") || t.contains("swim") || t.contains("walk") ||
           t.contains("cardio") || t.contains("cycl")
}

private func kraftCount(for phase: CyclePhase, in workouts: [WorkoutEntry]) -> Int {
    workouts.filter { $0.phase == phase && isKraft($0) }.count
}

private func ausdauerCount(for phase: CyclePhase, in workouts: [WorkoutEntry]) -> Int {
    workouts.filter { $0.phase == phase && isAusdauer($0) }.count
}

private func prCount(for phase: CyclePhase, in workouts: [WorkoutEntry]) -> Int {
    workouts.filter { $0.phase == phase && $0.isPR }.count
}

private func avgRPE(for phase: CyclePhase, in workouts: [WorkoutEntry]) -> Double? {
    let vals = workouts.filter { $0.phase == phase }.compactMap { $0.rpe }
    guard vals.count >= 3 else { return nil }
    return Double(vals.reduce(0, +)) / Double(vals.count)
}

private func bestPRPhase(in workouts: [WorkoutEntry]) -> CyclePhase? {
    CyclePhase.allCases
        .filter { prCount(for: $0, in: workouts) > 0 }
        .max(by: { prCount(for: $0, in: workouts) < prCount(for: $1, in: workouts) })
}

private func maxBarValue(in workouts: [WorkoutEntry]) -> Int {
    let counts = CyclePhase.allCases.flatMap {
        [kraftCount(for: $0, in: workouts), ausdauerCount(for: $0, in: workouts)]
    }
    return max(counts.max() ?? 1, 1)
}

// MARK: - Hero Section

private struct PerformanceHeroSection: View {
    let allWorkouts: [WorkoutEntry]

    var body: some View {
        let phase = bestPRPhase(in: allWorkouts)

        let title: String = {
            guard let p = phase else {
                return String(localized: "performance.hero.title.noData", defaultValue: "Dein Performance-Fenster")
            }
            return String(format: String(localized: "performance.hero.title.phase", defaultValue: "Dein Kraft-Fenster: %@"), p.localizedName)
        }()

        let insight: String = {
            guard let p = phase else {
                return String(localized: "performance.hero.insight.noData", defaultValue: "Markiere Workouts als PR um dein Performance-Fenster zu entdecken.")
            }
            let kCount = kraftCount(for: p, in: allWorkouts)
            let rpe = avgRPE(for: p, in: allWorkouts)
            if let rpe = rpe {
                return String(format: String(localized: "performance.hero.insight.withRPE", defaultValue: "Du trainierst in der %@ am intensivsten — %d Kraft-Einheiten mit Ø RPE %@."), p.localizedName, kCount, String(format: "%.1f", rpe))
            }
            return String(format: String(localized: "performance.hero.insight.withPR", defaultValue: "In der %@ hast du die meisten persönlichen Rekorde gesetzt."), p.localizedName)
        }()

        ZStack {
            // Ambient glow
            Circle()
                .fill(CyclePhase.ovulation.accentColor.opacity(0.10))
                .frame(width: 200, height: 200)
                .blur(radius: 55)

            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "performance.hero.label", defaultValue: "Performance Profil"))
                    .font(.caption.weight(.bold)).fontDesign(.rounded)
                    .tracking(1.2)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                Text(title)
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)

                Text(insight)
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                if let p = phase {
                    PhaseChip(phase: p)
                        .padding(.top, 4)
                }
            }
            .padding(.horizontal, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 12)
    }
}

// MARK: - Phase Chip

private struct PhaseChip: View {
    let phase: CyclePhase

    var body: some View {
        Text(phase.localizedName)
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .foregroundStyle(phase.accentColor)
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(
                Capsule(style: .continuous)
                    .fill(phase.accentColor.opacity(0.15))
            )
    }
}

// MARK: - Bar Chart Section

private struct BarChartSection: View {
    let allWorkouts: [WorkoutEntry]

    var body: some View {
        let mv = maxBarValue(in: allWorkouts)

        VStack(alignment: .leading, spacing: 16) {
            // Header
            HStack(alignment: .center, spacing: 8) {
                Text(String(localized: "performance.chart.title", defaultValue: "Trainings nach Phase"))
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)

                Capsule(style: .continuous)
                    .fill(Color.secondary.opacity(0.12))
                    .frame(height: 20)
                    .overlay(
                        Text(String(localized: "performance.chart.subtitle", defaultValue: "Kraft vs. Ausdauer"))
                            .font(.caption2.weight(.medium)).fontDesign(.rounded)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                    )
            }

            // Legend
            HStack(spacing: 16) {
                LegendDot(color: CyclePhase.ovulation.accentColor,
                          label: String(localized: "performance.legend.strength", defaultValue: "Kraft"))
                LegendDot(color: Color.primary.opacity(0.2),
                          label: String(localized: "performance.legend.endurance", defaultValue: "Ausdauer"))
            }

            // Chart bars
            HStack(alignment: .bottom, spacing: 0) {
                ForEach(CyclePhase.allCases) { phase in
                    PhaseBarColumn(phase: phase, allWorkouts: allWorkouts, maxVal: mv)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(16)
        .glassStyle(cornerRadius: 24)
    }
}

private struct LegendDot: View {
    let color: Color
    let label: String

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)
            Text(label)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
        }
    }
}

private struct PhaseBarColumn: View {
    let phase: CyclePhase
    let allWorkouts: [WorkoutEntry]
    let maxVal: Int

    var body: some View {
        let kc = kraftCount(for: phase, in: allWorkouts)
        let ac = ausdauerCount(for: phase, in: allWorkouts)

        VStack(spacing: 6) {
            HStack(alignment: .bottom, spacing: 3) {
                SingleBar(count: kc, color: phase.accentColor, maxVal: maxVal)
                SingleBar(count: ac, color: Color.primary.opacity(0.2), maxVal: maxVal)
            }

            Text(phase.localizedName)
                .font(.caption.weight(.bold)).fontDesign(.rounded)
                .foregroundStyle(phase.accentColor.opacity(0.8))
                .tracking(0.3)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct SingleBar: View {
    let count: Int
    let color: Color
    let maxVal: Int

    var body: some View {
        let fraction = maxVal > 0 ? Double(count) / Double(maxVal) : 0
        let height = max(4.0, fraction * 120)

        VStack(spacing: 4) {
            if count > 0 {
                Text("\(count)")
                    .font(.caption.weight(.bold)).fontDesign(.rounded)
                    .foregroundStyle(color)
            }
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(color)
                .frame(width: 16, height: height)
        }
    }
}

// MARK: - Featured PR Card

private struct FeaturedPRCardSection: View {
    let allWorkouts: [WorkoutEntry]

    var body: some View {
        if let phase = bestPRPhase(in: allWorkouts) {
            let prs = prCount(for: phase, in: allWorkouts)

            ZStack(alignment: .leading) {
                LinearGradient(
                    colors: [
                        CyclePhase.ovulation.accentColor.opacity(0.85),
                        CyclePhase.ovulation.accentColor.opacity(0.55)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(CyclePhase.ovulation.accentColor)

                        Text(String(localized: "performance.pr.label", defaultValue: "Dein Power-Fenster"))
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.85))
                    }

                    Text(phase.localizedName)
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)

                    Text(String(format: String(localized: "performance.pr.count", defaultValue: "%d PRs gesetzt"), prs))
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.9))
                }
                .padding(20)
            }
        }
    }
}

// MARK: - RPE Section

private struct RPESection: View {
    let allWorkouts: [WorkoutEntry]

    var body: some View {
        let hasAny = CyclePhase.allCases.contains { avgRPE(for: $0, in: allWorkouts) != nil }

        if hasAny {
            VStack(alignment: .leading, spacing: 12) {
                Text(String(localized: "performance.rpe.title", defaultValue: "Ø Belastung (RPE) nach Phase"))
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)

                HStack(spacing: 10) {
                    ForEach(CyclePhase.allCases) { phase in
                        RPETile(phase: phase, allWorkouts: allWorkouts)
                    }
                }
            }
        }
    }
}

private struct RPETile: View {
    let phase: CyclePhase
    let allWorkouts: [WorkoutEntry]

    var body: some View {
        let rpe = avgRPE(for: phase, in: allWorkouts)
        let rpeText = rpe.map { String(format: "%.1f", $0) } ?? "–"
        let valueColor: Color = rpe != nil ? phase.accentColor : .secondary

        VStack(spacing: 4) {
            Text(phase.localizedName)
                .font(.caption2.weight(.medium)).fontDesign(.rounded)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(rpeText)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(valueColor)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 6)
        .background(AppDesign.Palette.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Info Card

private struct InfoCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "performance.info.title", defaultValue: "Warum variiert deine Leistung?"))
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)

            Text(String(localized: "performance.info.body", defaultValue: "Östrogen in der Follikel- und Ovulationsphase steigert Kraft, Explosivität und Regeneration. Progesteron in der Lutealphase kann die Ausdauerleistung beeinflussen — Krafteinheiten bleiben oft stabil. Dein Körper gibt dir Signale: Höre auf dein RPE."))
                .font(.system(size: 13, weight: .regular, design: .rounded))
                .foregroundStyle(.secondary)
                .lineSpacing(3)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassStyle(cornerRadius: 20)
    }
}
