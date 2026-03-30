import SwiftUI
import Charts

struct PRAnalyseSheet: View {
    @Environment(\.dismiss) private var dismiss

    let workouts: [WorkoutEntry]

    // MARK: - Computed

    private var prWorkouts: [WorkoutEntry] {
        workouts.filter { $0.isPR }.sorted { $0.date > $1.date }
    }

    private var totalPRs: Int { prWorkouts.count }

    private var prsByPhase: [(phase: CyclePhase, count: Int)] {
        CyclePhase.allCases.map { phase in
            (phase: phase, count: prWorkouts.filter { $0.phase == phase }.count)
        }
    }

    private var bestPhase: CyclePhase? {
        prsByPhase.max(by: { $0.count < $1.count }).flatMap { $0.count > 0 ? $0.phase : nil }
    }

    /// PRs pro Monat (letzte 6 Monate, ältester zuerst)
    private var monthlyPRs: [(month: Date, count: Int)] {
        let cal = Calendar.current
        let now = Date()
        var result: [(Date, Int)] = []
        for offset in stride(from: 5, through: 0, by: -1) {
            guard let anchor = cal.date(byAdding: .month, value: -offset, to: now),
                  let monthStart = cal.date(from: cal.dateComponents([.year, .month], from: anchor)),
                  let monthEnd = cal.date(byAdding: .month, value: 1, to: monthStart) else { continue }
            let count = prWorkouts.filter { $0.date >= monthStart && $0.date < monthEnd }.count
            result.append((monthStart, count))
        }
        return result
    }

    private var maxPRMonth: Int { monthlyPRs.map(\.count).max() ?? 1 }

    private var prRateLabel: String {
        let latest = monthlyPRs.last?.count ?? 0
        if latest >= 4 { return String(localized: "pr.rate.high", defaultValue: "Hoch") }
        if latest >= 2 { return String(localized: "pr.rate.medium", defaultValue: "Mittel") }
        return String(localized: "pr.rate.low", defaultValue: "Gering")
    }

    private var maxRPEInPRs: Int? { prWorkouts.compactMap { $0.rpe }.max() }
    private var avgRPEInPRs: Double? {
        let vals = prWorkouts.compactMap { $0.rpe }
        guard !vals.isEmpty else { return nil }
        return Double(vals.reduce(0, +)) / Double(vals.count)
    }
    private var avgRPENormal: Double? {
        let vals = workouts.filter { !$0.isPR }.compactMap { $0.rpe }
        guard !vals.isEmpty else { return nil }
        return Double(vals.reduce(0, +)) / Double(vals.count)
    }

    private let gold = CyclePhase.ovulation.accentColor

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    heroSection
                    if monthlyPRs.contains(where: { $0.count > 0 }) {
                        verlaufSection
                    }
                    erfolgsquoteSection
                    if avgRPEInPRs != nil || maxRPEInPRs != nil {
                        belastungsMetriken
                    }
                    if !prWorkouts.isEmpty {
                        kuerzlicheRekorde
                    }
                    biologieCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .background(AppDesign.Palette.screenBackground.ignoresSafeArea())
            .navigationTitle(String(localized: "pr.title", defaultValue: "PR-Analyse"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) { dismiss() }
                        .fontWeight(.semibold)
                        .foregroundStyle(gold)
                }
            }
        }
    }

    // MARK: - Hero

    private var heroSection: some View {
        ZStack(alignment: .topTrailing) {
            Circle()
                .fill(CyclePhase.follicular.accentColor.opacity(0.15))
                .frame(width: 200, height: 200)
                .blur(radius: 70)
                .offset(x: 40, y: -40)

            VStack(alignment: .leading, spacing: 8) {
                Text(String(localized: "pr.hero.label", defaultValue: "Power-Zeit"))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(CyclePhase.follicular.accentColor)
                    .tracking(1.8)
                    .textCase(.uppercase)

                VStack(alignment: .leading, spacing: 0) {
                    Text(String(format: String(localized: "pr.hero.count", defaultValue: "%d neue PRs"), totalPRs))
                        .font(.system(size: 42, weight: .heavy, design: .rounded))
                        .foregroundStyle(.primary)
                    Text(String(localized: "pr.hero.subtitle", defaultValue: "diesen Zyklus"))
                        .font(.system(size: 42, weight: .heavy, design: .rounded))
                        .foregroundStyle(CyclePhase.follicular.accentColor)
                        .underline(color: CyclePhase.follicular.accentColor.opacity(0.3))
                }

                if let best = bestPhase {
                    Text(String(format: String(localized: "pr.hero.insight", defaultValue: "Deine Ovulationsphase zeigt ihre Wirkung. Die meisten PRs fallen in die %@."), best.localizedName))
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineSpacing(3)
                        .padding(.top, 4)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, 8)
    }

    // MARK: - PR-Verlauf (Monats-Balken)

    private struct MonthBar: Identifiable {
        let id: Int
        let month: Date
        let count: Int
        let isLatest: Bool
    }

    private var monthBars: [MonthBar] {
        let data = monthlyPRs
        return data.enumerated().map { idx, item in
            MonthBar(id: idx, month: item.month, count: item.count, isLatest: idx == data.count - 1)
        }
    }

    private var verlaufSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "pr.verlauf.title", defaultValue: "PR-Verlauf"))
                .font(.system(size: 18, weight: .bold, design: .rounded))

            GeometryReader { geo in
                let bars = monthBars
                let total = bars.count
                let spacing: CGFloat = 10
                let barW = max(8, (geo.size.width - CGFloat(max(total - 1, 0)) * spacing) / CGFloat(max(total, 1)))
                HStack(alignment: .bottom, spacing: spacing) {
                    ForEach(bars) { bar in
                        let fraction = maxPRMonth > 0 ? CGFloat(bar.count) / CGFloat(maxPRMonth) : 0
                        let cal = Calendar.current
                        let monthLabel = cal.shortMonthSymbols[cal.component(.month, from: bar.month) - 1].uppercased()
                        VStack(alignment: .center, spacing: 6) {
                            if bar.isLatest && bar.count > 0 {
                                Text("\(bar.count)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(gold)
                            } else {
                                Color.clear.frame(height: 14)
                            }
                            ZStack(alignment: .bottom) {
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(Color.primary.opacity(0.07))
                                    .frame(height: geo.size.height * 0.72)
                                if bar.count > 0 {
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(bar.isLatest ? gold : Color.primary.opacity(0.25))
                                        .frame(height: max(6, geo.size.height * 0.72 * fraction))
                                        .shadow(color: bar.isLatest ? gold.opacity(0.35) : .clear,
                                                radius: 8, x: 0, y: 0)
                                }
                            }
                            Text(monthLabel)
                                .font(.caption2.weight(bar.isLatest ? .bold : .medium))
                                .foregroundStyle(bar.isLatest ? gold : .secondary)
                        }
                        .frame(width: barW)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
            .frame(height: 180)
            .padding(18)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: gold.opacity(0.10), radius: 20, x: 0, y: 8)
        }
    }

    // MARK: - Erfolgsquote nach Phase (count, kein %)

    private var erfolgsquoteSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "pr.byPhase.title", defaultValue: "PRs nach Phase"))
                .font(.system(size: 18, weight: .bold, design: .rounded))

            // Top row: Menstruation + Follikel
            HStack(spacing: 12) {
                ForEach([CyclePhase.menstruation, CyclePhase.follicular], id: \.self) { phase in
                    let count = prsByPhase.first(where: { $0.phase == phase })?.count ?? 0
                    phaseCountCard(phase: phase, count: count, isWide: false)
                }
            }

            // Ovulation — featured full-width
            let ovCount = prsByPhase.first(where: { $0.phase == .ovulation })?.count ?? 0
            ZStack(alignment: .centerLastTextBaseline) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(gold.opacity(0.06))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, 16)

                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(String(localized: "pr.ovulation.peak.label", defaultValue: "Ovulation (Peak)"))
                            .font(.caption.weight(.heavy))
                            .foregroundStyle(gold)
                            .tracking(1.0)
                            .textCase(.uppercase)
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(ovCount)")
                                .font(.system(size: 46, weight: .heavy, design: .rounded))
                                .foregroundStyle(gold)
                            Text(String(localized: "pr.unit", defaultValue: "PRs"))
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(gold.opacity(0.7))
                        }
                    }
                    Spacer()
                    ZStack {
                        Circle()
                            .stroke(gold.opacity(0.25), lineWidth: 3)
                            .frame(width: 52, height: 52)
                        Image(systemName: "trophy.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(gold)
                    }
                }
                .padding(20)
            }
            .background(gold.opacity(0.08), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(gold.opacity(0.25), lineWidth: 2)
            }

            // Luteal — wide row
            let lutealCount = prsByPhase.first(where: { $0.phase == .luteal })?.count ?? 0
            HStack {
                Text(CyclePhase.luteal.localizedName.uppercased())
                    .font(.caption.weight(.bold))
                    .foregroundStyle(CyclePhase.luteal.accentColor)
                    .tracking(1.0)
                Spacer()
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(lutealCount)")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                    Image(systemName: "arrow.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    private func phaseCountCard(phase: CyclePhase, count: Int, isWide: Bool) -> some View {
        let trendIcon = count > 0 ? "arrow.up" : "minus"
        let trendColor: Color = count > 0 ? phase.accentColor : .secondary

        return VStack(alignment: .leading, spacing: 10) {
            Text(phase.localizedName.uppercased())
                .font(.caption.weight(.bold))
                .foregroundStyle(phase.accentColor)
                .tracking(0.8)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(count)")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                Image(systemName: trendIcon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(trendColor)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 100)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Belastungs-Metriken

    private var belastungsMetriken: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "pr.metrics.title", defaultValue: "Belastungs-Metriken"))
                .font(.system(size: 18, weight: .bold, design: .rounded))

            VStack(spacing: 0) {
                if let maxRPE = maxRPEInPRs {
                    metricsRow(
                        icon: "bolt.heart.fill", iconColor: .red.opacity(0.8),
                        label: String(localized: "pr.metrics.maxRPE", defaultValue: "Maximales RPE"),
                        value: "\(maxRPE) / 10",
                        comparisonLabel: String(localized: "pr.metrics.normalAvg", defaultValue: "Normal Ø"),
                        comparisonValue: avgRPENormal.map { String(format: "%.0f", $0) }
                    )
                }
                if maxRPEInPRs != nil && avgRPEInPRs != nil {
                    Divider()
                        .padding(.horizontal, 16)
                        .opacity(0.15)
                }
                if let avgRPE = avgRPEInPRs {
                    metricsRow(
                        icon: "bolt.fill", iconColor: gold,
                        label: String(localized: "pr.metrics.avgRPE", defaultValue: "Ø RPE bei PRs"),
                        value: String(format: "%.1f", avgRPE),
                        comparisonLabel: String(localized: "pr.metrics.normalAvg", defaultValue: "Normal Ø"),
                        comparisonValue: avgRPENormal.map { String(format: "%.1f", $0) }
                    )
                }
            }
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    private func metricsRow(icon: String, iconColor: Color, label: String, value: String, comparisonLabel: String, comparisonValue: String?) -> some View {
        HStack(spacing: 14) {
            ZStack {
                Circle().fill(iconColor.opacity(0.12)).frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(iconColor)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.system(size: 17, weight: .bold, design: .rounded))
            }
            Spacer()
            if let val = comparisonValue {
                VStack(alignment: .trailing, spacing: 2) {
                    Text(comparisonLabel)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Text(val)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    // MARK: - Kürzliche Rekorde

    private var kuerzlicheRekorde: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "pr.recent.title", defaultValue: "Kürzliche Rekorde"))
                .font(.system(size: 18, weight: .bold, design: .rounded))

            VStack(spacing: 8) {
                ForEach(Array(prWorkouts.prefix(5))) { workout in
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(workout.phase.accentColor.opacity(0.12))
                                .frame(width: 44, height: 44)
                            Image(systemName: "trophy.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(workout.phase.accentColor)
                        }

                        VStack(alignment: .leading, spacing: 3) {
                            Text(workout.workoutType.isEmpty
                                 ? String(localized: "workout.type.default", defaultValue: "Training")
                                 : workout.workoutType)
                                .font(.system(size: 14, weight: .bold))
                            HStack(spacing: 6) {
                                Text(workout.date.formatted(.dateTime.day().month(.abbreviated)))
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                                if let rpe = workout.rpe {
                                    Text("· RPE \(rpe)")
                                        .font(.system(size: 11))
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }

                        Spacer()

                        Text(workout.phase.localizedName.uppercased())
                            .font(.caption.weight(.bold))
                            .foregroundStyle(workout.phase.accentColor)
                            .tracking(0.6)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(workout.phase.accentColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 6))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
        }
    }

    // MARK: - Biologie-Karte (dynamisch nach tatsächlicher Best-Phase)

    private var biologieCard: some View {
        let phase = bestPhase ?? .ovulation
        let color = phase.accentColor

        return ZStack(alignment: .bottomLeading) {
            Image(systemName: "staroflife.fill")
                .font(.system(size: 100))
                .foregroundStyle(color.opacity(0.05))
                .offset(x: -20, y: 20)

            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "atom")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(color)
                    Text(String(localized: "pr.biology.title", defaultValue: "Warum das funktioniert"))
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                }

                Text(prBiologyText(for: phase))
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(4)
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [color.opacity(0.12), color.opacity(0.04)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(color.opacity(0.15), lineWidth: 1)
        }
    }

    private func prBiologyText(for phase: CyclePhase) -> String {
        switch phase {
        case .ovulation:
            return String(localized: "pr.biology.ovulation", defaultValue: "Während der Ovulationsphase erreichen Östrogen und Testosteron ihren zyklischen Höhepunkt. Diese hormonelle Synergie optimiert die neuromuskuläre Ansteuerung und fördert die Maximalkraft — dein biologisches Fenster für Bestleistungen.")
        case .follicular:
            return String(localized: "pr.biology.follicular", defaultValue: "In der Follikelphase steigt Östrogen kontinuierlich an. Das verbessert die Stimmung, Energie und Kraftausdauer spürbar. Viele Sportlerinnen erleben in dieser Phase ihre stärksten Trainingseinheiten.")
        case .luteal:
            return String(localized: "pr.biology.luteal", defaultValue: "Die frühe Lutealphase kann trotz erhöhtem Progesteron kraftvoll sein. Deine Daten zeigen, dass du auch in dieser Phase PRs erreichst — das spricht für eine starke Grundfitness.")
        case .menstruation:
            return String(localized: "pr.biology.menstruation", defaultValue: "PRs während der Menstruationsphase zeugen von bemerkenswerter mentaler Stärke. Trotz möglicher Beschwerden bringst du in dieser Phase Bestleistungen — das ist außergewöhnlich.")
        }
    }
}
