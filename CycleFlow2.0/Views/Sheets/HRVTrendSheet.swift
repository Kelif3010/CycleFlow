import SwiftUI
import Charts
import SwiftData

struct HRVTrendSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \DailyHealthContext.date) private var allContexts: [DailyHealthContext]

    // MARK: - Computed Properties

    private var last60Days: [DailyHealthContext] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -60, to: Date()) ?? Date()
        return allContexts.filter { $0.date >= cutoff && $0.heartRateVariability != nil }
            .sorted { $0.date < $1.date }
    }

    private var baseline: Double? {
        let cutoff = Calendar.current.date(byAdding: .day, value: -90, to: Date()) ?? Date()
        let vals = allContexts.filter { $0.date >= cutoff }
            .compactMap(\.heartRateVariability).sorted()
        guard !vals.isEmpty else { return nil }
        return vals[vals.count / 2]
    }

    private var latestHRV: Double? { last60Days.last?.heartRateVariability }

    private var deviationFromBaseline: Double? {
        guard let hrv = latestHRV, let base = baseline else { return nil }
        return hrv - base
    }

    private func avgHRV(for phase: CyclePhase) -> Double? {
        let vals = allContexts.filter { $0.phase == phase }.compactMap(\.heartRateVariability)
        guard vals.count >= 3 else { return nil }
        return vals.reduce(0, +) / Double(vals.count)
    }

    private var bestHRVPhase: CyclePhase? {
        CyclePhase.allCases.compactMap { p -> (CyclePhase, Double)? in
            guard let v = avgHRV(for: p) else { return nil }
            return (p, v)
        }.max(by: { $0.1 < $1.1 })?.0
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ZStack {
                AppDesign.Palette.screenBackground
                    .ignoresSafeArea()

                if last60Days.count < 5 {
                    ContentUnavailableView(
                        String(localized: "hrv.empty.title", defaultValue: "Noch keine HRV-Daten"),
                        systemImage: "waveform.path.ecg",
                        description: Text(String(localized: "hrv.empty.description", defaultValue: "Verbinde Apple Health und aktiviere die HRV-Erfassung, damit deine Daten hier erscheinen."))
                    )
                } else {
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: AppDesign.Spacing.sectionSpacing) {
                            heroSection
                            chartSection
                            phaseBentoSection
                            infoCard
                        }
                        .padding(.horizontal, AppDesign.Spacing.screenPadding)
                        .padding(.bottom, 32)
                    }
                }
            }
            .navigationTitle(String(localized: "hrv.title", defaultValue: "HRV & Zyklus"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) { dismiss() }
                        .foregroundStyle(CyclePhase.follicular.accentColor)
                        .fontDesign(.rounded)
                }
            }
        }
    }

    // MARK: - Hero Section

    private var heroSection: some View {
        HStack(alignment: .top, spacing: 16) {
            // Icon
            ZStack {
                Circle()
                    .fill(CyclePhase.follicular.accentColor.opacity(0.12))
                    .frame(width: 52, height: 52)
                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 28, weight: .medium))
                    .foregroundStyle(CyclePhase.follicular.accentColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "hrv.hero.label", defaultValue: "HRV & Zyklus"))
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .tracking(1.2)
                    .textCase(.uppercase)

                if let hrv = latestHRV {
                    Text("\(Int(hrv)) ms")
                        .font(.system(size: 64, weight: .heavy, design: .rounded))
                        .foregroundStyle(CyclePhase.follicular.accentColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }

                if let dev = deviationFromBaseline {
                    deviationBadge(dev)
                }

                Text(String(localized: "hrv.hero.lastMeasurement", defaultValue: "Letzter Messwert"))
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(AppDesign.Spacing.cardPadding)
        .background(AppDesign.Palette.cardBackground,
                    in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
    }

    @ViewBuilder
    private func deviationBadge(_ deviation: Double) -> some View {
        let isPositive = deviation >= 0
        let color: Color = isPositive ? .green : .orange
        let prefix = isPositive ? "+" : ""

        Text(String(format: String(localized: "hrv.deviation.label", defaultValue: "%@ ms vs. Baseline"), "\(prefix)\(String(format: "%.0f", deviation))"))
            .font(.system(size: 12, weight: .semibold, design: .rounded))
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.12), in: Capsule())
    }

    // MARK: - Chart Section

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(String(localized: "hrv.chart.title", defaultValue: "Verlauf"))
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .foregroundStyle(.primary)
                Spacer()
                Text(String(localized: "common.last60days", defaultValue: "Letzte 60 Tage"))
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.secondary.opacity(0.1), in: Capsule())
            }

            Chart {
                ForEach(last60Days) { ctx in
                    if let hrv = ctx.heartRateVariability {
                        LineMark(
                            x: .value("Datum", ctx.date, unit: .day),
                            y: .value("HRV", hrv)
                        )
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(ctx.phase?.accentColor ?? Color.primary.opacity(0.4))
                        .lineStyle(StrokeStyle(lineWidth: 2))

                        PointMark(
                            x: .value("Datum", ctx.date, unit: .day),
                            y: .value("HRV", hrv)
                        )
                        .foregroundStyle(ctx.phase?.accentColor ?? Color.primary.opacity(0.4))
                        .symbolSize(20)
                    }
                }

                if let base = baseline {
                    RuleMark(y: .value("Baseline", base))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                        .foregroundStyle(Color.primary.opacity(0.3))
                        .annotation(position: .trailing, alignment: .center) {
                            Text(String(localized: "hrv.chart.baseline", defaultValue: "Basis"))
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 14)) { _ in
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                        .font(.caption2)
                }
            }
            .chartYAxis {
                AxisMarks { val in
                    AxisGridLine().foregroundStyle(Color.primary.opacity(0.05))
                    AxisValueLabel {
                        if let v = val.as(Double.self) {
                            Text("\(Int(v)) ms").font(.caption2)
                        }
                    }
                }
            }
            .frame(height: 180)

            // Phase color legend
            HStack(spacing: 16) {
                ForEach(CyclePhase.allCases) { phase in
                    HStack(spacing: 5) {
                        Circle()
                            .fill(phase.accentColor)
                            .frame(width: 8, height: 8)
                        Text(phase.localizedName)
                            .font(.caption.weight(.medium)).fontDesign(.rounded)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(16)
        .glassStyle(cornerRadius: 24)
    }

    // MARK: - Phase Bento Section

    private var phaseBentoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "hrv.byPhase.title", defaultValue: "HRV nach Phase"))
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)

            LazyVGrid(
                columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                spacing: 12
            ) {
                ForEach(CyclePhase.allCases) { phase in
                    phaseCard(phase)
                }
            }

            if let best = bestHRVPhase {
                Text(String(format: String(localized: "hrv.byPhase.insight", defaultValue: "Deine HRV ist in der %@ am höchsten — typisch für steigendes Östrogen."), best.localizedName))
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .italic()
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
            }
        }
    }

    private func phaseCard(_ phase: CyclePhase) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(phase.accentColor)
                    .frame(width: 8, height: 8)
                Text(phase.localizedName)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            let unitLabel = String(localized: "hrv.unit.avg", defaultValue: "ms Ø")

            if let avg = avgHRV(for: phase) {
                HStack(alignment: .lastTextBaseline, spacing: 3) {
                    Text("\(Int(avg))")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                    Text(unitLabel)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(phase.accentColor)
                }
            } else {
                HStack(alignment: .lastTextBaseline, spacing: 3) {
                    Text("–")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                    Text(unitLabel)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(phase.accentColor)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(AppDesign.Palette.cardBackground,
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Info Card

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "hrv.info.title", defaultValue: "Was sagt deine HRV?"))
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary)

            Text(String(localized: "hrv.info.body", defaultValue: "HRV (Herzratenvariabilität) misst die Variation zwischen deinen Herzschlägen — ein Zeichen für Erholungsfähigkeit. Höhere HRV bedeutet meist bessere Regeneration. Östrogen in der Follikelphase unterstützt das Nervensystem, was sich oft in einer höheren HRV zeigt. In der Lutealphase kann Progesteron die HRV leicht senken — das ist physiologisch normal."))
                .font(.system(size: 13, weight: .regular, design: .rounded))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(AppDesign.Spacing.cardPadding)
        .glassStyle(cornerRadius: AppDesign.Radius.card)
    }
}

// MARK: - Preview

#Preview {
    HRVTrendSheet()
        .modelContainer(for: DailyHealthContext.self, inMemory: true)
}
