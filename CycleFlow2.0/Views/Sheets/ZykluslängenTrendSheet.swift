import SwiftUI
import Charts

struct ZykluslängenTrendSheet: View {
    @Environment(\.dismiss) private var dismiss

    let records: [CycleRecord]
    let settings: CycleSettings

    @State private var showAllCycles = false

    // MARK: - Computed Data

    private var completedRecords: [CycleRecord] {
        records
            .filter { $0.calculatedLength != nil && !$0.isSeed }
            .sorted { $0.startDate < $1.startDate }
    }

    private var lengths: [Int] {
        completedRecords.compactMap { $0.calculatedLength }
    }

    private var averageLength: Double? {
        guard !lengths.isEmpty else { return nil }
        return Double(lengths.reduce(0, +)) / Double(lengths.count)
    }

    private var standardDeviation: Double? {
        guard lengths.count >= 2, let avg = averageLength else { return nil }
        let variance = lengths.map { pow(Double($0) - avg, 2) }.reduce(0, +) / Double(lengths.count)
        return sqrt(variance)
    }

    private var regularityLabel: String {
        guard let sd = standardDeviation else {
            return String(localized: "cycle.regularity.noData", defaultValue: "Noch wenig Daten")
        }
        if sd <= 2 { return String(localized: "cycle.regularity.veryRegular", defaultValue: "Sehr regelmäßig") }
        if sd <= 4 { return String(localized: "cycle.regularity.slightlyVariable", defaultValue: "Leicht variabel") }
        return String(localized: "cycle.regularity.variable", defaultValue: "Variabel")
    }

    private var regularityColor: Color {
        guard let sd = standardDeviation else { return .secondary }
        if sd <= 2 { return Color(red: 0.18, green: 0.61, blue: 0.44) }
        if sd <= 4 { return .orange }
        return .red
    }

    private var variationFormatted: String {
        guard let sd = standardDeviation else { return "–" }
        return String(format: String(localized: "cycle.variation.format", defaultValue: "+/- %.0f Tage"), sd.rounded())
    }

    private var variationFraction: Double {
        guard let sd = standardDeviation else { return 0 }
        return min(sd / 7.0, 1.0)
    }

    /// Ø dieser Zyklen vs. Ø der Zyklen vom Vorjahr
    private var yearDelta: Double? {
        let cal = Calendar.current
        let thisYear = cal.component(.year, from: Date())
        let thisYearLengths = completedRecords
            .filter { cal.component(.year, from: $0.startDate) == thisYear }
            .compactMap { $0.calculatedLength }
        let lastYearLengths = completedRecords
            .filter { cal.component(.year, from: $0.startDate) == thisYear - 1 }
            .compactMap { $0.calculatedLength }
        guard !thisYearLengths.isEmpty, !lastYearLengths.isEmpty else { return nil }
        let thisAvg = Double(thisYearLengths.reduce(0, +)) / Double(thisYearLengths.count)
        let lastAvg = Double(lastYearLengths.reduce(0, +)) / Double(lastYearLengths.count)
        return thisAvg - lastAvg
    }

    private var trendInsightText: String? {
        guard lengths.count >= 2, let avg = averageLength else { return nil }
        let recent = Array(lengths.suffix(4))
        guard !recent.isEmpty else { return nil }
        let minL = recent.min()!, maxL = recent.max()!
        let avgInt = Int(avg.rounded())
        if minL == maxL {
            return String(format: String(localized: "cycle.insight.constant", defaultValue: "Dein Zyklus war in den letzten %d Perioden konstant bei %d Tagen."), recent.count, minL)
        }
        return String(format: String(localized: "cycle.insight.range", defaultValue: "Dein Zyklus lag in den letzten %d Perioden zwischen %d und %d Tagen (Ø %d)."), recent.count, minL, maxL, avgInt)
    }

    private var displayedCycles: [CycleRecord] {
        let reversed = completedRecords.reversed() as [CycleRecord]
        return showAllCycles ? reversed : Array(reversed.prefix(4))
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if completedRecords.isEmpty {
                        noDataView
                    } else {
                        heroChartSection
                        bentoMetrics
                        if let text = trendInsightText {
                            insightCard(text: text)
                        }
                        cycleTableSection
                        educationalFooter
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .background(AppDesign.Palette.screenBackground.ignoresSafeArea())
            .navigationTitle(String(localized: "cycle.trend.title", defaultValue: "Zykluslängen-Trend"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.none, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) { dismiss() }
                        .fontWeight(.semibold)
                        .foregroundStyle(CyclePhase.menstruation.accentColor)
                }
            }
        }
    }

    // MARK: - Hero Chart

    private var heroChartSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Top row
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(String(format: String(localized: "cycle.chart.lastNCycles", defaultValue: "Letzte %d Zyklen"), min(lengths.count, 6)))
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.secondary)
                    Text(String(localized: "cycle.chart.subtitle", defaultValue: "Zyklusdauer in Tagen"))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.tertiary)
                        .tracking(0.8)
                        .textCase(.uppercase)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    if let avg = averageLength {
                        Text(String(format: String(localized: "cycle.avg.format", defaultValue: "Ø %d"), Int(avg.rounded())))
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(CyclePhase.menstruation.accentColor)
                    }
                    Text(String(localized: "unit.days", defaultValue: "Tage"))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.bottom, 20)

            // Bar chart
            if lengths.count >= 2 {
                barsView
                    .frame(height: 140)
            }
        }
        .padding(20)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var barsView: some View {
        let chartRecords = Array(completedRecords.suffix(6))
        let maxLen = (chartRecords.compactMap { $0.calculatedLength }.max() ?? 35) + 2
        let avg = averageLength ?? 28.0

        return GeometryReader { geo in
            ZStack(alignment: .bottom) {
                // Dashed average line
                let avgFraction = avg / Double(maxLen)
                let lineY = geo.size.height * (1 - avgFraction)
                Path { path in
                    path.move(to: CGPoint(x: 0, y: lineY))
                    path.addLine(to: CGPoint(x: geo.size.width, y: lineY))
                }
                .stroke(
                    style: StrokeStyle(lineWidth: 1, dash: [5, 4])
                )
                .foregroundStyle(CyclePhase.menstruation.accentColor.opacity(0.4))

                // AVG label
                Text(String(format: String(localized: "cycle.avg.label", defaultValue: "AVG %d"), Int(avg.rounded())))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(CyclePhase.menstruation.accentColor.opacity(0.7))
                    .padding(.horizontal, 4)
                    .background(AppDesign.Palette.cardBackground)
                    .offset(x: 4, y: lineY - geo.size.height)

                // Bars
                HStack(alignment: .bottom, spacing: 8) {
                    ForEach(Array(chartRecords.enumerated()), id: \.element.id) { idx, record in
                        let length = record.calculatedLength ?? 0
                        let fraction = Double(length) / Double(maxLen)
                        let isLatest = idx == chartRecords.count - 1
                        let cal = Calendar.current
                        let month = cal.shortMonthSymbols[
                            cal.component(.month, from: record.startDate) - 1
                        ].uppercased()

                        VStack(alignment: .center, spacing: 5) {
                            if isLatest {
                                Text("\(length)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(CyclePhase.menstruation.accentColor)
                            }

                            ZStack(alignment: .bottom) {
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(Color.primary.opacity(0.08))
                                    .frame(height: geo.size.height * 0.85)

                                if isLatest {
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    CyclePhase.menstruation.accentColor.opacity(0.9),
                                                    CyclePhase.menstruation.secondaryColor.opacity(0.8)
                                                ],
                                                startPoint: .top,
                                                endPoint: .bottom
                                            )
                                        )
                                        .shadow(color: CyclePhase.menstruation.accentColor.opacity(0.25),
                                                radius: 8, x: 0, y: 4)
                                        .frame(height: geo.size.height * 0.85 * fraction)
                                } else {
                                    let deviation = abs(Double(length) - avg)
                                    let barColor: Color = deviation <= 2 ? Color.primary.opacity(0.35)
                                        : deviation <= 4 ? .orange.opacity(0.55)
                                        : .red.opacity(0.55)
                                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                                        .fill(barColor)
                                        .frame(height: geo.size.height * 0.85 * fraction)
                                }
                            }

                            Text(month)
                                .font(.caption2.weight(isLatest ? .bold : .medium))
                                .foregroundStyle(isLatest ? CyclePhase.menstruation.accentColor : .secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }

    // MARK: - Bento Metrics

    private var bentoMetrics: some View {
        HStack(alignment: .top, spacing: 12) {
            // Left: Regularity (tall card)
            VStack(alignment: .leading, spacing: 0) {
                ZStack {
                    Circle()
                        .fill(CyclePhase.menstruation.accentColor.opacity(0.12))
                        .frame(width: 40, height: 40)
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(CyclePhase.menstruation.accentColor)
                }
                Spacer()
                VStack(alignment: .leading, spacing: 3) {
                    Text(String(localized: "cycle.metric.regularity", defaultValue: "Regelmäßigkeit"))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .tracking(0.6)
                        .textCase(.uppercase)
                    Text(regularityLabel)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(regularityColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity)
            .aspectRatio(1, contentMode: .fit)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

            // Right: two stacked cards
            VStack(spacing: 12) {
                // Variation
                VStack(alignment: .leading, spacing: 6) {
                    Text(String(localized: "cycle.metric.variation", defaultValue: "Variation"))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .tracking(0.6)
                        .textCase(.uppercase)
                    Text(variationFormatted)
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                    GeometryReader { g in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color.primary.opacity(0.08))
                                .frame(height: 4)
                            Capsule()
                                .fill(regularityColor)
                                .frame(width: g.size.width * variationFraction, height: 4)
                        }
                    }
                    .frame(height: 4)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                // Year comparison
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "cycle.metric.yearComparison", defaultValue: "Vergleich Vorjahr"))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .tracking(0.6)
                        .textCase(.uppercase)
                    if let delta = yearDelta {
                        Text(String(format: "%+.1f Tage", delta))
                            .font(.system(size: 19, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        let yearLabel: String = {
                            if delta < 0 { return String(localized: "cycle.yearDelta.shorter", defaultValue: "Kürzer als letztes Jahr") }
                            if delta > 0 { return String(localized: "cycle.yearDelta.longer", defaultValue: "Länger als letztes Jahr") }
                            return String(localized: "cycle.yearDelta.same", defaultValue: "Gleich wie letztes Jahr")
                        }()
                        Label(yearLabel, systemImage: delta < 0 ? "arrow.down" : delta > 0 ? "arrow.up" : "minus")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(regularityColor)
                            .labelStyle(.titleAndIcon)
                    } else {
                        Text("–")
                            .font(.system(size: 19, weight: .bold, design: .rounded))
                            .foregroundStyle(.secondary)
                        Text(String(localized: "cycle.metric.notEnoughData", defaultValue: "Zu wenig Daten"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - Insight Card

    private func insightCard(text: String) -> some View {
        ZStack(alignment: .topTrailing) {
            Image(systemName: "sparkles")
                .font(.system(size: 52))
                .foregroundStyle(CyclePhase.menstruation.accentColor.opacity(0.08))
                .padding(12)

            VStack(alignment: .leading, spacing: 10) {
                Label(String(localized: "cycle.insight.label", defaultValue: "Dein Trend-Insight"), systemImage: "lightbulb.fill")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                Text(text)
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(3)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
        }
        .background(AppDesign.Palette.elevatedBackground, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    // MARK: - Cycle Table

    private var cycleTableSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(String(localized: "cycle.table.title", defaultValue: "Alle Zyklen"))
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                Spacer()
                Text(String(format: String(localized: "cycle.table.count", defaultValue: "%d Zyklen"), completedRecords.count))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(CyclePhase.menstruation.accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(CyclePhase.menstruation.accentColor.opacity(0.10), in: Capsule())
            }

            VStack(spacing: 0) {
                // Header row
                HStack {
                    Text(String(localized: "cycle.table.header.period", defaultValue: "Zeitraum"))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(String(localized: "cycle.table.header.duration", defaultValue: "Dauer"))
                        .frame(width: 60, alignment: .center)
                    Text(String(localized: "cycle.table.header.status", defaultValue: "Status"))
                        .frame(width: 48, alignment: .trailing)
                }
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
                .tracking(0.7)
                .textCase(.uppercase)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(AppDesign.Palette.cardBackground.opacity(0.5))

                ForEach(Array(displayedCycles.enumerated()), id: \.element.id) { idx, record in
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(record.startDate.formatted(.dateTime.day().month(.abbreviated).year()))
                                .font(.system(size: 13, weight: .semibold))
                            if let end = record.endDate {
                                Text(String(format: String(localized: "cycle.table.until", defaultValue: "bis %@"), end.formatted(.dateTime.day().month(.abbreviated))))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            } else {
                                Text(String(localized: "cycle.table.ongoing", defaultValue: "Laufend"))
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(regularityColor)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)

                        if let length = record.calculatedLength {
                            HStack(alignment: .firstTextBaseline, spacing: 2) {
                                Text("\(length)")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                Text(String(localized: "unit.days", defaultValue: "Tage"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(width: 60, alignment: .center)
                        } else {
                            Text("–")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(.secondary)
                                .frame(width: 60, alignment: .center)
                        }

                        // Status dot
                        Circle()
                            .fill(deviationColor(for: record))
                            .frame(width: 8, height: 8)
                            .frame(width: 48, alignment: .trailing)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 13)
                    .background(
                        idx % 2 == 0
                            ? AppDesign.Palette.cardBackground
                            : AppDesign.Palette.cardBackground.opacity(0.6)
                    )
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

            if completedRecords.count > 4 {
                Button {
                    withAnimation(.spring(duration: 0.35)) {
                        showAllCycles.toggle()
                    }
                } label: {
                    Text(showAllCycles
                         ? String(localized: "cycle.table.showLess", defaultValue: "Weniger anzeigen")
                         : String(localized: "cycle.table.showAll", defaultValue: "Komplette Historie anzeigen"))
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppDesign.Palette.elevatedBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func deviationColor(for record: CycleRecord) -> Color {
        guard let length = record.calculatedLength, let avg = averageLength else {
            return regularityColor
        }
        let dev = abs(Double(length) - avg)
        if dev <= 2 { return Color(red: 0.18, green: 0.61, blue: 0.44) }
        if dev <= 4 { return .orange }
        return .red
    }

    // MARK: - Educational Footer

    private var educationalFooter: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: "graduationcap.fill")
                .font(.system(size: 26))
                .foregroundStyle(CyclePhase.menstruation.secondaryColor.opacity(0.7))
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "cycle.footer.title", defaultValue: "Wusstest du?"))
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                Text(String(localized: "cycle.footer.body", defaultValue: "Eine konstante Zykluslänge ist oft ein Zeichen für regelmäßige Eisprünge. Schwankungen von bis zu 7 Tagen gelten medizinisch noch als normal."))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassStyle(cornerRadius: 24)
    }

    // MARK: - No Data

    private var noDataView: some View {
        ContentUnavailableView(
            String(localized: "cycle.empty.title", defaultValue: "Noch keine Zyklen"),
            systemImage: "calendar.circle",
            description: Text(String(localized: "cycle.empty.description", defaultValue: "Logge deine Perioden um deinen Zykluslängen-Verlauf zu sehen."))
        )
        .padding(.vertical, 40)
    }
}
