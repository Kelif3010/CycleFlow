import SwiftUI
import SwiftData

struct PhaseInsightDetailSheet: View {
    let phase: CyclePhase
    let settings: CycleSettings
    let records: [CycleRecord]
    let healthContexts: [DailyHealthContext]

    @Environment(\.dismiss) private var dismiss
    @Query(sort: \WorkoutEntry.date, order: .reverse) private var allWorkouts: [WorkoutEntry]

    // MARK: - Computed: phase workouts

    private var phaseWorkouts: [WorkoutEntry] {
        allWorkouts.filter { $0.phase == phase }
    }

    private var recentWorkouts: [WorkoutEntry] {
        Array(phaseWorkouts.prefix(5))
    }

    private var totalMinutes: Int {
        Int(phaseWorkouts.reduce(0) { $0 + $1.durationSeconds } / 60)
    }

    private var prCount: Int {
        phaseWorkouts.filter { $0.isPR }.count
    }

    private var avgRPE: Double? {
        let withRPE = phaseWorkouts.compactMap { $0.rpe }
        guard !withRPE.isEmpty else { return nil }
        return Double(withRPE.reduce(0, +)) / Double(withRPE.count)
    }

    // MARK: - Health signal comparisons

    private func avgHRV(for p: CyclePhase) -> Double? {
        let vals = healthContexts.filter { $0.phase == p }.compactMap(\.heartRateVariability)
        guard vals.count >= 3 else { return nil }
        return vals.reduce(0, +) / Double(vals.count)
    }

    private func avgRHR(for p: CyclePhase) -> Double? {
        let vals = healthContexts.filter { $0.phase == p }.compactMap(\.restingHeartRate)
        guard vals.count >= 3 else { return nil }
        return vals.reduce(0, +) / Double(vals.count)
    }

    private func avgSleep(for p: CyclePhase) -> Double? {
        let vals = healthContexts.filter { $0.phase == p }.compactMap(\.sleepDurationHours)
        guard vals.count >= 3 else { return nil }
        return vals.reduce(0, +) / Double(vals.count)
    }

    /// Generates up to 3 natural-language health signal sentences comparing this phase to others.
    private var healthSignalInsights: [(icon: String, text: String)] {
        var results: [(icon: String, text: String)] = []
        let otherPhases = CyclePhase.allCases.filter { $0 != phase }

        // HRV
        if let myHRV = avgHRV(for: phase) {
            let comparisons = otherPhases.compactMap { p -> (CyclePhase, Double)? in
                guard let v = avgHRV(for: p) else { return nil }
                return (p, myHRV - v)
            }
            if let best = comparisons.max(by: { abs($0.1) < abs($1.1) }), abs(best.1) >= 4 {
                let diff = Int(abs(best.1).rounded())
                let dir = best.1 > 0
                    ? String(localized: "compare.higher", defaultValue: "höher")
                    : String(localized: "compare.lower", defaultValue: "niedriger")
                results.append((
                    icon: "waveform.path.ecg",
                    text: String(format: String(localized: "insight.hrv_diff", defaultValue: "Deine HRV ist in dieser Phase durchschnittlich %d ms %@ als in der %@."), diff, dir, best.0.localizedName)
                ))
            }
        }

        // Resting heart rate
        if let myRHR = avgRHR(for: phase) {
            let comparisons = otherPhases.compactMap { p -> (CyclePhase, Double)? in
                guard let v = avgRHR(for: p) else { return nil }
                return (p, v - myRHR)
            }
            if let best = comparisons.max(by: { abs($0.1) < abs($1.1) }), abs(best.1) >= 2 {
                let diff = Int(abs(best.1).rounded())
                let dir = best.1 > 0
                    ? String(localized: "compare.lower", defaultValue: "niedriger")
                    : String(localized: "compare.higher", defaultValue: "höher")
                results.append((
                    icon: "heart.fill",
                    text: String(format: String(localized: "insight.rhr_diff", defaultValue: "Dein Ruhepuls liegt hier %d Schläge %@ als in der %@."), diff, dir, best.0.localizedName)
                ))
            }
        }

        // Sleep duration
        if let mySleep = avgSleep(for: phase) {
            let comparisons = otherPhases.compactMap { p -> (CyclePhase, Double)? in
                guard let v = avgSleep(for: p) else { return nil }
                return (p, mySleep - v)
            }
            if let best = comparisons.max(by: { abs($0.1) < abs($1.1) }), abs(best.1) >= 0.25 {
                let mins = Int((abs(best.1) * 60).rounded())
                let dir = best.1 > 0
                    ? String(localized: "compare.longer", defaultValue: "länger")
                    : String(localized: "compare.shorter", defaultValue: "kürzer")
                results.append((
                    icon: "moon.fill",
                    text: String(format: String(localized: "insight.sleep_diff", defaultValue: "Du schläfst in dieser Phase durchschnittlich %d Minuten %@ als in der %@."), mins, dir, best.0.localizedName)
                ))
            }
        }

        return results
    }

    // MARK: - Phase palette

    private var accentColor: Color {
        switch phase {
        case .menstruation: return Color(red: 0.85, green: 0.35, blue: 0.40)
        case .follicular:   return Color(red: 0.30, green: 0.65, blue: 0.55)
        case .ovulation:    return Color(red: 0.95, green: 0.65, blue: 0.25)
        case .luteal:       return Color(red: 0.50, green: 0.40, blue: 0.80)
        }
    }

    // MARK: - Phase strings

    private var editorialTitle: String {
        switch phase {
        case .menstruation: return String(localized: "phase.editorial.menstruation", defaultValue: "Regeneration")
        case .follicular:   return String(localized: "phase.editorial.follicular", defaultValue: "Aufbau-Phase")
        case .ovulation:    return String(localized: "phase.editorial.ovulation", defaultValue: "Dein Energie-Peak")
        case .luteal:       return String(localized: "phase.editorial.luteal", defaultValue: "Balance & Kraft")
        }
    }

    private var phaseTagRange: String {
        let pd = settings.manualPeriodDuration ?? 5
        let cl = settings.manualCycleLength    ?? 28
        switch phase {
        case .menstruation: return String(format: String(localized: "phase.tagRange.days", defaultValue: "Tag 1–%d"), pd)
        case .follicular:   return String(format: String(localized: "phase.tagRange.days_range", defaultValue: "Tag %d–%d"), pd + 1, cl / 2 - 1)
        case .ovulation:    return String(format: String(localized: "phase.tagRange.days_range", defaultValue: "Tag %d–%d"), cl / 2 - 1, cl / 2 + 1)
        case .luteal:       return String(format: String(localized: "phase.tagRange.days_range", defaultValue: "Tag %d–%d"), cl / 2 + 2, cl)
        }
    }

    private var expertTipTitle: String {
        switch phase {
        case .menstruation: return String(localized: "phase.expertTip.title.menstruation", defaultValue: "Zeit für Regeneration")
        case .follicular:   return String(localized: "phase.expertTip.title.follicular", defaultValue: "Jetzt Kraft aufbauen")
        case .ovulation:    return String(localized: "phase.expertTip.title.ovulation", defaultValue: "Nutze dein Power-Fenster")
        case .luteal:       return String(localized: "phase.expertTip.title.luteal", defaultValue: "Intensität bewusst steuern")
        }
    }

    private var expertTipBullets: [String] {
        switch phase {
        case .menstruation:
            return [
                String(localized: "phase.expertTip.bullet.menstruation.1", defaultValue: "Sanfte Bewegung statt Pause — Durchblutung lindert Krämpfe."),
                String(localized: "phase.expertTip.bullet.menstruation.2", defaultValue: "Intensität nach Körpergefühl anpassen, nicht nach Plan."),
            ]
        case .follicular:
            return [
                String(localized: "phase.expertTip.bullet.follicular.1", defaultValue: "Jetzt sind Kraft-PRs am wahrscheinlichsten — nutze das Fenster."),
                String(localized: "phase.expertTip.bullet.follicular.2", defaultValue: "Erholunszeit ist kürzer, Belastbarkeit höher als in anderen Phasen."),
            ]
        case .ovulation:
            return [
                String(localized: "phase.expertTip.bullet.ovulation.1", defaultValue: "Maximalkraft und Koordination auf dem Höhepunkt — ideal für Heavy Lifts."),
                String(localized: "phase.expertTip.bullet.ovulation.2", defaultValue: "Das Energie-Fenster ist kurz. Jetzt pushen."),
            ]
        case .luteal:
            return [
                String(localized: "phase.expertTip.bullet.luteal.1", defaultValue: "Intensität moderat halten — Ausdauer variiert, Kraft bleibt oft erhalten."),
                String(localized: "phase.expertTip.bullet.luteal.2", defaultValue: "Körpersignale ernst nehmen: mehr Schlaf, weniger Push bei Erschöpfung."),
            ]
        }
    }

    // MARK: - Helpers

    private func workoutTypeIcon(_ type: String) -> String {
        let lower = type.lowercased()
        if lower.contains("yoga") || lower.contains("dehn") { return "figure.yoga" }
        if lower.contains("lauf") || lower.contains("run") || lower.contains("jogg") { return "figure.run" }
        if lower.contains("rad") || lower.contains("bike") || lower.contains("cycl") { return "figure.outdoor.cycle" }
        if lower.contains("swim") || lower.contains("schwimm") { return "figure.pool.swim" }
        if lower.contains("kraft") || lower.contains("weight") || lower.contains("lift") ||
           lower.contains("deadlift") || lower.contains("bench") || lower.contains("squat") { return "dumbbell.fill" }
        if lower.contains("walk") || lower.contains("spazier") { return "figure.walk" }
        if lower.contains("hiit") { return "bolt.fill" }
        return "figure.strengthtraining.traditional"
    }

    private func formattedDuration(_ totalMin: Int) -> String {
        if totalMin >= 60 {
            let h = totalMin / 60
            let m = totalMin % 60
            return m == 0 ? "\(h)h" : "\(h)h \(m)m"
        }
        return "\(totalMin) min"
    }

    private func relativeDateLabel(_ date: Date) -> String {
        let calendar = Calendar.current
        let now = Date()
        let days = calendar.dateComponents([.day],
                                           from: calendar.startOfDay(for: date),
                                           to: calendar.startOfDay(for: now)).day ?? 0
        switch days {
        case 0:     return String(localized: "date.today", defaultValue: "Heute")
        case 1:     return String(localized: "date.yesterday", defaultValue: "Gestern")
        case 2...6: return String(format: String(localized: "date.daysAgo", defaultValue: "Vor %d Tagen"), days)
        default:
            let fmt = DateFormatter()
            fmt.dateStyle = .short
            fmt.timeStyle = .none
            return fmt.string(from: date)
        }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ZStack {
                AppDesign.Palette.screenBackground
                    .ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 16) {
                        heroCard
                        activityList
                        healthSignalSection
                        expertTipCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 32)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(phase.localizedName)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) { dismiss() }
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(accentColor)
                }
            }
        }
    }

    // MARK: - Hero Card

    private var heroCard: some View {
        ZStack(alignment: .topTrailing) {
            // Ambient glow
            Circle()
                .fill(accentColor.opacity(0.12))
                .frame(width: 220, height: 220)
                .blur(radius: 60)
                .offset(x: 40, y: -30)

            VStack(spacing: 0) {
                // Top section: left editorial + right workout count
                HStack(alignment: .top, spacing: 12) {
                    // Left: chip badges + editorial title
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            // Phase chip
                            Text(phase.localizedName.uppercased())
                                .font(.caption.weight(.bold)).fontDesign(.rounded)
                                .foregroundStyle(accentColor)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(accentColor.opacity(0.10), in: Capsule())

                            // Tag X–Y badge
                            Text(phaseTagRange)
                                .font(.caption.weight(.bold)).fontDesign(.rounded)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.primary.opacity(0.06), in: Capsule())
                        }

                        Text(editorialTitle)
                            .font(.system(size: 36, weight: .heavy, design: .rounded))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer()

                    // Right: big workout count
                    VStack(spacing: 2) {
                        Text("\(phaseWorkouts.count)")
                            .font(.system(size: 46, weight: .bold, design: .rounded))
                            .foregroundStyle(accentColor)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)

                        Text(String(localized: "phase.workouts.label", defaultValue: "Workouts"))
                            .font(.caption.weight(.bold)).fontDesign(.rounded)
                            .foregroundStyle(.secondary)
                            .tracking(1)
                            .textCase(.uppercase)
                    }
                }
                .padding(.top, 20)
                .padding(.horizontal, 20)
                .padding(.bottom, 16)

                // Separator
                Rectangle()
                    .fill(Color.primary.opacity(0.08))
                    .frame(height: 1)
                    .padding(.horizontal, 20)

                // Bottom 2-col grid: Duration + PRs
                HStack(spacing: 0) {
                    // Duration
                    HStack(spacing: 8) {
                        Image(systemName: "clock")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(accentColor)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(String(localized: "phase.duration.label", defaultValue: "Dauer"))
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(.secondary)
                            Text(formattedDuration(totalMinutes))
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(.primary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Rectangle()
                        .fill(Color.primary.opacity(0.08))
                        .frame(width: 1, height: 36)

                    Rectangle()
                        .fill(Color.primary.opacity(0.08))
                        .frame(width: 1, height: 36)

                    // PRs
                    HStack(spacing: 8) {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(accentColor)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(String(localized: "phase.prs.label", defaultValue: "PRs"))
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(.secondary)
                            Text("\(prCount)")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(.primary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    if let rpe = avgRPE {
                        Rectangle()
                            .fill(Color.primary.opacity(0.08))
                            .frame(width: 1, height: 36)

                        // Avg RPE
                        HStack(spacing: 8) {
                            Image(systemName: "gauge.medium")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(accentColor)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(String(localized: "phase.rpe.label", defaultValue: "Ø RPE"))
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .foregroundStyle(.secondary)
                                Text(String(format: "%.1f", rpe))
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(.primary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
        }
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .clipped()
    }

    // MARK: - Stats Row

    private var statsRow: some View {
        HStack(spacing: 10) {
            statTile(
                value: "\(phaseWorkouts.count)",
                label: String(localized: "phase.stats.units", defaultValue: "Einheiten")
            )
            statTile(
                value: formattedDuration(totalMinutes),
                label: String(localized: "phase.stats.duration", defaultValue: "Dauer")
            )
            statTile(
                value: avgRPE.map { String(format: "%.1f", $0) } ?? "–",
                label: String(localized: "phase.stats.avgRPE", defaultValue: "Ø RPE")
            )
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            String(format: String(localized: "phase.stats.accessibility", defaultValue: "%@ Einheiten, Dauer %@, Ø RPE %@"),
                   "\(phaseWorkouts.count)",
                   formattedDuration(totalMinutes),
                   avgRPE.map { String(format: "%.1f", $0) } ?? "–"
            )
        )
    }

    private func statTile(value: String, label: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(label)
                .font(.caption.weight(.bold)).fontDesign(.rounded)
                .foregroundStyle(.secondary)
                .tracking(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 10)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Activity List

    private var activityList: some View {
        VStack(spacing: 12) {
            // Header
            HStack(alignment: .firstTextBaseline) {
                Text(String(localized: "phase.activities.title", defaultValue: "Activities"))
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                Spacer()
                Text(phase.localizedName.uppercased())
                    .font(.caption.weight(.bold)).fontDesign(.rounded)
                    .foregroundStyle(accentColor)
                    .tracking(0.8)
            }

            if recentWorkouts.isEmpty {
                ContentUnavailableView(
                    String(localized: "phase.activities.empty.title", defaultValue: "Keine Einheiten"),
                    systemImage: "figure.strengthtraining.traditional",
                    description: Text(String(localized: "phase.activities.empty.description", defaultValue: "In dieser Phase wurden noch keine Workouts erfasst."))
                )
                .padding(.vertical, 24)
            } else {
                VStack(spacing: 10) {
                    ForEach(recentWorkouts) { workout in
                        workoutRow(workout)
                    }

                    if phaseWorkouts.count > 5 {
                        Text(String(format: String(localized: "phase.activities.more", defaultValue: "+ %d weitere Einheiten"), phaseWorkouts.count - 5))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.top, 4)
                    }
                }
            }
        }
    }

    private func workoutRow(_ workout: WorkoutEntry) -> some View {
        HStack(spacing: 12) {
            // Icon circle
            ZStack {
                Circle()
                    .fill(accentColor.opacity(0.12))
                    .frame(width: 44, height: 44)
                Image(systemName: workoutTypeIcon(workout.workoutType))
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(accentColor)
            }

            // Middle: type + duration/RPE
            VStack(alignment: .leading, spacing: 3) {
                Text(workout.workoutType.isEmpty
                     ? String(localized: "workout.type.default", defaultValue: "Training")
                     : workout.workoutType)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                let mins = Int(workout.durationSeconds / 60)
                let subText: String = {
                    if let rpe = workout.rpe {
                        return "\(mins) min · RPE \(rpe)"
                    }
                    return "\(mins) min"
                }()

                Text(subText)
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Right: date + PR trophy
            VStack(alignment: .trailing, spacing: 3) {
                Text(relativeDateLabel(workout.date).uppercased())
                    .font(.caption.weight(.bold)).fontDesign(.rounded)
                    .foregroundStyle(.secondary)
                    .tracking(0.5)
                    .lineLimit(1)

                if workout.isPR {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.yellow)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Health Signal Section

    @ViewBuilder
    private var healthSignalSection: some View {
        let insights = healthSignalInsights
        if !insights.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "phase.bodySignals.title", defaultValue: "Körpersignale"))
                    .font(.caption.weight(.bold)).fontDesign(.rounded)
                    .foregroundStyle(.secondary)
                    .tracking(1.2)
                    .textCase(.uppercase)

                VStack(spacing: 8) {
                    ForEach(Array(insights.enumerated()), id: \.offset) { _, insight in
                        HStack(alignment: .top, spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(accentColor.opacity(0.12))
                                    .frame(width: 36, height: 36)
                                Image(systemName: insight.icon)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(accentColor)
                            }
                            Text(insight.text)
                                .font(.system(size: 13, weight: .regular, design: .rounded))
                                .foregroundStyle(.secondary)
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(AppDesign.Palette.cardBackground,
                                    in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
            }
        }
    }

    // MARK: - Expert Tip Card

    private var expertTipCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "phase.expertTip.label", defaultValue: "Trainings-Tipp"))
                .font(.caption.weight(.bold)).fontDesign(.rounded)
                .foregroundStyle(.secondary)
                .tracking(1.2)
                .textCase(.uppercase)

            Text(expertTipTitle)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(expertTipBullets, id: \.self) { bullet in
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(accentColor)
                            .frame(width: 5, height: 5)
                            .padding(.top, 6)
                        Text(bullet)
                            .font(.system(size: 14, weight: .regular, design: .rounded))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .glassStyle(cornerRadius: 24)
    }
}
