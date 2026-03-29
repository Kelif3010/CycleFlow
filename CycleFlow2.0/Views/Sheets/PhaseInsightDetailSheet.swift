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
                let dir = best.1 > 0 ? "höher" : "niedriger"
                results.append((
                    icon: "waveform.path.ecg",
                    text: "Deine HRV ist in dieser Phase durchschnittlich \(diff) ms \(dir) als in der \(best.0.localizedName)."
                ))
            }
        }

        // Resting heart rate
        if let myRHR = avgRHR(for: phase) {
            let comparisons = otherPhases.compactMap { p -> (CyclePhase, Double)? in
                guard let v = avgRHR(for: p) else { return nil }
                return (p, v - myRHR)  // positive = other is higher = this phase is lower
            }
            if let best = comparisons.max(by: { abs($0.1) < abs($1.1) }), abs(best.1) >= 2 {
                let diff = Int(abs(best.1).rounded())
                let dir = best.1 > 0 ? "niedriger" : "höher"
                results.append((
                    icon: "heart.fill",
                    text: "Dein Ruhepuls liegt hier \(diff) Schläge \(dir) als in der \(best.0.localizedName)."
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
                let dir = best.1 > 0 ? "länger" : "kürzer"
                results.append((
                    icon: "moon.fill",
                    text: "Du schläfst in dieser Phase durchschnittlich \(mins) Minuten \(dir) als in der \(best.0.localizedName)."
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
        case .menstruation: return "Regeneration"
        case .follicular:   return "Aufbau-Phase"
        case .ovulation:    return "Dein Energie-Peak"
        case .luteal:       return "Balance & Kraft"
        }
    }

    private var phaseTagRange: String {
        let pd = settings.manualPeriodDuration ?? 5
        let cl = settings.manualCycleLength    ?? 28
        switch phase {
        case .menstruation: return "Tag 1–\(pd)"
        case .follicular:   return "Tag \(pd + 1)–\(cl / 2 - 1)"
        case .ovulation:    return "Tag \(cl / 2 - 1)–\(cl / 2 + 1)"
        case .luteal:       return "Tag \(cl / 2 + 2)–\(cl)"
        }
    }

    private var expertTipTitle: String {
        switch phase {
        case .menstruation: return "Zeit für Regeneration"
        case .follicular:   return "Jetzt Kraft aufbauen"
        case .ovulation:    return "Nutze dein Power-Fenster"
        case .luteal:       return "Intensität bewusst steuern"
        }
    }

    private var expertTipBody: String {
        switch phase {
        case .menstruation:
            return "In dieser Phase liegt dein Östrogen und Testosteron auf dem Tiefpunkt. Sanfte Bewegung fördert die Durchblutung und kann Krämpfe lindern — ohne den Körper zu überlasten."
        case .follicular:
            return "Steigendes Östrogen macht diese Phase ideal für intensive Einheiten und neue Kraft-PRs. Dein Körper erholt sich schneller und die Motivation ist natürlich hoch."
        case .ovulation:
            return "Östrogen und LH erreichen ihren Höhepunkt. Neuromuskuläre Koordination und Maximalkraft sind auf dem Peak — ideal für schwere Lifts und High-Intensity-Training."
        case .luteal:
            return "Progesteron steigt an und kann die Ausdauer beeinflussen. Halte die Intensität moderat — Kraft bleibt oft erhalten, Ausdauer variiert. Höre auf deinen Körper."
        }
    }

    private var phaseName: String {
        switch phase {
        case .menstruation: return "Menstruation"
        case .follicular:   return "Follikelphase"
        case .ovulation:    return "Ovulation"
        case .luteal:       return "Lutealphase"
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
        case 0:     return "Heute"
        case 1:     return "Gestern"
        case 2...6: return "Vor \(days) Tagen"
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
                        statsRow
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
                    Text(phaseName)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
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
                            Text(phaseName.uppercased())
                                .font(.caption.weight(.bold)).fontDesign(.rounded)
                                .foregroundStyle(accentColor)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(accentColor.opacity(0.10), in: Capsule())

                            // Tag X–Y badge (Design 3)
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

                        Text("WORKOUTS")
                            .font(.caption.weight(.bold)).fontDesign(.rounded)
                            .foregroundStyle(.secondary)
                            .tracking(1)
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
                            Text("Dauer")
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

                    // PRs
                    HStack(spacing: 8) {
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(accentColor)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("PRs")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(.secondary)
                            Text("\(prCount)")
                                .font(.system(size: 16, weight: .bold, design: .rounded))
                                .foregroundStyle(.primary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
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
                label: "EINHEITEN"
            )
            statTile(
                value: formattedDuration(totalMinutes),
                label: "DAUER"
            )
            statTile(
                value: avgRPE.map { String(format: "%.1f", $0) } ?? "–",
                label: "Ø RPE"
            )
        }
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
                Text("Activities")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                Spacer()
                Text(phaseName.uppercased())
                    .font(.caption.weight(.bold)).fontDesign(.rounded)
                    .foregroundStyle(accentColor)
                    .tracking(0.8)
            }

            if recentWorkouts.isEmpty {
                ContentUnavailableView(
                    "Keine Einheiten",
                    systemImage: "figure.strengthtraining.traditional",
                    description: Text("In dieser Phase wurden noch keine Workouts erfasst.")
                )
                .padding(.vertical, 24)
            } else {
                VStack(spacing: 10) {
                    ForEach(recentWorkouts) { workout in
                        workoutRow(workout)
                    }

                    if phaseWorkouts.count > 5 {
                        Text("+ \(phaseWorkouts.count - 5) weitere Einheiten")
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
                Text(workout.workoutType.isEmpty ? "Training" : workout.workoutType)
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
                Text("KÖRPERSIGNALE")
                    .font(.caption.weight(.bold)).fontDesign(.rounded)
                    .foregroundStyle(.secondary)
                    .tracking(1.2)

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
            Text("EXPERTENTIPP")
                .font(.caption.weight(.bold)).fontDesign(.rounded)
                .foregroundStyle(.secondary)
                .tracking(1.2)

            Text(expertTipTitle)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Text(expertTipBody)
                .font(.system(size: 14, weight: .regular, design: .rounded))
                .foregroundStyle(.secondary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .glassStyle(cornerRadius: 24)
    }
}
