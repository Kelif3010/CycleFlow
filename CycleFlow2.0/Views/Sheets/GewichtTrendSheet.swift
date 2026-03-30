import SwiftUI
import Charts

struct GewichtTrendSheet: View {
    @Environment(\.dismiss) private var dismiss

    let metrics: [BodyMetric]
    let records: [CycleRecord]
    let settings: CycleSettings

    // MARK: - Computed Data

    private var weightMetrics: [BodyMetric] {
        metrics.filter { $0.weight != nil }.sorted { $0.date < $1.date }
    }

    private var last30Days: [BodyMetric] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        return weightMetrics.filter { $0.date >= cutoff }
    }

    private var currentWeight: Double? { weightMetrics.last?.weight }

    private var trendVsLastMonth: Double? {
        let cal = Calendar.current
        let now = Date()
        guard let start30 = cal.date(byAdding: .day, value: -30, to: now),
              let start60 = cal.date(byAdding: .day, value: -60, to: now) else { return nil }
        let recent = weightMetrics.filter { $0.date >= start30 }.compactMap { $0.weight }
        let previous = weightMetrics.filter { $0.date >= start60 && $0.date < start30 }.compactMap { $0.weight }
        guard recent.count >= 3, previous.count >= 3 else { return nil }
        let recentAvg = recent.reduce(0.0, +) / Double(recent.count)
        let prevAvg = previous.reduce(0.0, +) / Double(previous.count)
        return recentAvg - prevAvg
    }

    private var hasTwoCyclesOfData: Bool {
        records.filter { $0.calculatedLength != nil && !$0.isSeed }.count >= 2
    }

    /// Ø-Gewicht pro Phase + Delta zur Gesamt-Ø (nur wenn ≥2 Zyklen)
    private var phaseAverages: [(phase: CyclePhase, avg: Double, delta: Double)] {
        guard hasTwoCyclesOfData else { return [] }
        let withPhase = weightMetrics.filter { $0.phase != nil }
        guard !withPhase.isEmpty else { return [] }
        let overallAvg = withPhase.compactMap { $0.weight }.reduce(0, +) / Double(withPhase.count)
        let grouped = Dictionary(grouping: withPhase, by: { $0.phase! })
        return CyclePhase.allCases.compactMap { phase in
            let ws = (grouped[phase] ?? []).compactMap { $0.weight }
            guard !ws.isEmpty else { return nil }
            let avg = ws.reduce(0, +) / Double(ws.count)
            return (phase: phase, avg: avg, delta: avg - overallAvg)
        }
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if weightMetrics.isEmpty {
                        noDataView
                    } else {
                        heroSection
                        if last30Days.count >= 3 {
                            trendAnalyseSection
                        }
                        if !phaseAverages.isEmpty {
                            phasenVergleichSection
                        }
                        wichtigZuWissenCard
                        logButton
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 40)
            }
            .background(AppDesign.Palette.screenBackground.ignoresSafeArea())
            .navigationTitle(String(localized: "weight.trend.title", defaultValue: "Gewichtstrend"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) { dismiss() }
                        .fontWeight(.semibold)
                        .foregroundStyle(CyclePhase.menstruation.accentColor)
                }
            }
        }
    }

    // MARK: - Hero

    private var heroSection: some View {
        ZStack(alignment: .topTrailing) {
            // Ambient glow
            Circle()
                .fill(CyclePhase.menstruation.accentColor.opacity(0.10))
                .frame(width: 180, height: 180)
                .blur(radius: 50)
                .offset(x: 40, y: -20)

            VStack(alignment: .leading, spacing: 12) {
                Text(String(localized: "weight.current.label", defaultValue: "Aktuelles Gewicht"))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .tracking(1.2)
                    .textCase(.uppercase)

                if let weight = currentWeight {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(String(format: "%.1f", weight))
                            .font(.system(size: 64, weight: .heavy, design: .rounded))
                            .foregroundStyle(.primary)
                        Text(String(localized: "unit.kg", defaultValue: "kg"))
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(CyclePhase.menstruation.accentColor)
                    }
                }

                if let trend = trendVsLastMonth {
                    let isUp = trend > 0.05
                    let isDown = trend < -0.05
                    let icon = isUp ? "arrow.up" : isDown ? "arrow.down" : "minus"
                    let color: Color = isDown ? Color(red: 0.18, green: 0.61, blue: 0.44)
                        : isUp ? .orange : .secondary

                    HStack(spacing: 6) {
                        Image(systemName: icon)
                            .font(.system(size: 12, weight: .bold))
                        Text(String(format: String(localized: "weight.trend.vs_lastmonth", defaultValue: "%+.1f kg vs. Vormonat"), trend))
                            .font(.system(size: 13, weight: .semibold))
                    }
                    .foregroundStyle(color)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(color.opacity(0.14), in: Capsule())
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, 8)
    }

    // MARK: - Trend-Analyse (Chart)

    private var trendAnalyseSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(String(localized: "weight.trend.analyse.title", defaultValue: "Trend-Analyse"))
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                Spacer()
                Text(String(localized: "common.last30days", defaultValue: "Letzte 30 Tage"))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(AppDesign.Palette.cardBackground, in: Capsule())
            }

            ZStack(alignment: .bottom) {
                // Phase background bands + line chart
                Chart {
                    phaseAreaMarks
                    weightLineMarks
                    weightPointMarks
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                        AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                            .font(.caption2)
                    }
                }
                .chartYAxis {
                    AxisMarks { val in
                        AxisGridLine()
                            .foregroundStyle(Color.primary.opacity(0.05))
                        AxisValueLabel {
                            if let v = val.as(Double.self) {
                                Text(String(format: "%.0f", v))
                                    .font(.caption2)
                            }
                        }
                    }
                }
                .frame(height: 200)

                // Phase labels at bottom
                HStack {
                    ForEach(CyclePhase.allCases, id: \.self) { phase in
                        Text(phase.localizedName)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(phase.accentColor.opacity(0.7))
                            .tracking(0.4)
                            .frame(maxWidth: .infinity)
                            .minimumScaleFactor(0.8)
                            .lineLimit(1)
                    }
                }
                .padding(.bottom, 6)
            }
            .padding(16)
            .glassStyle(cornerRadius: 24)

            // Legend
            HStack(spacing: 20) {
                legendDot(color: CyclePhase.menstruation.accentColor,
                          label: String(localized: "weight.legend.measured", defaultValue: "Gemessen"))
                legendDot(color: .orange,
                          label: String(localized: "weight.legend.waterRetention", defaultValue: "Wassereinlagerung"))
            }
            .padding(.horizontal, 4)
        }
    }

    @ChartContentBuilder
    private var phaseAreaMarks: some ChartContent {
        // Tinted background areas per phase
        ForEach(last30Days) { metric in
            if let phase = metric.phase, let weight = metric.weight {
                AreaMark(
                    x: .value("Datum", metric.date, unit: .day),
                    yStart: .value("min", weight - 0.3),
                    yEnd: .value("max", weight + 0.3)
                )
                .foregroundStyle(phase.accentColor.opacity(0.06))
                .interpolationMethod(.catmullRom)
            }
        }
    }

    @ChartContentBuilder
    private var weightLineMarks: some ChartContent {
        ForEach(last30Days) { metric in
            if let weight = metric.weight {
                LineMark(
                    x: .value("Datum", metric.date, unit: .day),
                    y: .value("Gewicht", weight)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: CyclePhase.allCases.map { $0.accentColor },
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .lineStyle(StrokeStyle(lineWidth: 2.5))
            }
        }
    }

    @ChartContentBuilder
    private var weightPointMarks: some ChartContent {
        ForEach(last30Days) { metric in
            if let weight = metric.weight {
                PointMark(
                    x: .value("Datum", metric.date, unit: .day),
                    y: .value("Gewicht", weight)
                )
                .foregroundStyle(metric.isBloated ? Color.orange : (metric.phase?.accentColor ?? .primary))
                .symbolSize(metric.isBloated ? 55 : 25)
            }
        }
    }

    // MARK: - Phasen-Vergleich Bento

    private var phasenVergleichSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "weight.phaseComparison.title", defaultValue: "Phasen-Vergleich"))
                .font(.system(size: 20, weight: .bold, design: .rounded))

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(phaseAverages, id: \.phase) { item in
                    phaseCard(item: item)
                }
            }
        }
    }

    private func phaseCard(item: (phase: CyclePhase, avg: Double, delta: Double)) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(item.phase.accentColor)
                    .frame(width: 8, height: 8)
                Text(item.phase.localizedName)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Text(String(format: "%.1f kg", item.avg))
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            let deltaAbs = abs(item.delta)
            let isNeutral = deltaAbs < 0.2
            let isHigh = item.delta > 0.2
            let deltaColor: Color = isNeutral ? .secondary : isHigh ? .red.opacity(0.8) : Color(red: 0.18, green: 0.61, blue: 0.44)
            let deltaText = isNeutral
                ? String(localized: "weight.phase.baseAvg", defaultValue: "Basis Ø")
                : String(format: String(localized: "weight.phase.deltaAvg", defaultValue: "%+.1f kg Ø"), item.delta)

            Text(deltaText)
                .font(.caption.weight(.semibold))
                .foregroundStyle(deltaColor)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Wichtig zu wissen

    private var wichtigZuWissenCard: some View {
        HStack(alignment: .top, spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.purple.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.purple.opacity(0.85))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "weight.info.title", defaultValue: "Wichtig zu wissen"))
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.purple.opacity(0.9))

                Text(String(localized: "weight.info.body1", defaultValue: "Schwankungen von **0,5 – 2,0 kg** sind während der Luteal- und Menstruationsphase vollkommen normal."))
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(3)

                Text(String(localized: "weight.info.body2", defaultValue: "Verantwortlich ist vor allem das Hormon Progesteron, das Wasser im Gewebe einlagert. Das ist kein Fettaufbau, sondern ein natürlicher biologischer Prozess."))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary.opacity(0.8))
                    .italic()
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(2)
                    .padding(.top, 2)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassStyle(cornerRadius: 24)
    }

    // MARK: - Log Button

    private var logButton: some View {
        // Nutzer soll zum Heute-Tab navigieren → Sheet schließen
        Button {
            dismiss()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus")
                    .font(.system(size: 14, weight: .bold))
                Text(String(localized: "weight.log.button", defaultValue: "Heutiges Gewicht loggen"))
                    .font(.system(size: 15, weight: .bold, design: .rounded))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    colors: [CyclePhase.menstruation.accentColor, Color(red: 0.55, green: 0.10, blue: 0.10)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: Capsule()
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - No Data

    private var noDataView: some View {
        ContentUnavailableView(
            String(localized: "weight.empty.title", defaultValue: "Noch keine Gewichtsdaten"),
            systemImage: "scalemass",
            description: Text(String(localized: "weight.empty.description", defaultValue: "Logge dein Gewicht oder verbinde Apple Health um deinen Verlauf zu sehen."))
        )
        .padding(.vertical, 40)
    }

    // MARK: - Helpers

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
        }
    }
}
