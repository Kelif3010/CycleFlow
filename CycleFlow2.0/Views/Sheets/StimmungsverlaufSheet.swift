import SwiftUI
import Charts

struct StimmungsverlaufSheet: View {
    @Environment(\.dismiss) private var dismiss

    let settings: CycleSettings

    // Loaded on init from UserDefaults
    private let checkinRecords: [MorningCheckinViewModel.CheckinRecord]

    init(settings: CycleSettings) {
        self.settings = settings
        self.checkinRecords = MorningCheckinViewModel.storedRecords(limit: 60)
            .sorted { $0.date < $1.date }
    }

    private var last28Records: [MorningCheckinViewModel.CheckinRecord] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -28, to: Date()) ?? Date()
        return checkinRecords.filter { $0.date >= cutoff }
    }

    private var hasEnoughData: Bool { last28Records.count >= 3 }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    if !hasEnoughData {
                        noDataView
                    } else {
                        energyChartSection
                        sleepQualityChartSection
                        if !moodRows.isEmpty {
                            moodSummarySection
                        }
                    }
                    dataSourceFooter
                }
                .padding(AppDesign.Spacing.screenPadding)
                .padding(.bottom, 32)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle(String(localized: "stimmung.title", defaultValue: "Stimmungsverlauf"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) { dismiss() }
                }
            }
        }
    }

    // MARK: - Energy Chart

    private var energyChartSection: some View {
        stimmungSection(
            title: String(localized: "stimmung.energy.title", defaultValue: "Energie (letzte 28 Tage)")
        ) {
            Chart(last28Records) { record in
                PointMark(
                    x: .value("Datum", record.date, unit: .day),
                    y: .value("Energie", record.data.energyLevel)
                )
                .foregroundStyle(energyColor(record.data.energyLevel).gradient)
                .symbolSize(50)

                LineMark(
                    x: .value("Datum", record.date, unit: .day),
                    y: .value("Energie", record.data.energyLevel)
                )
                .foregroundStyle(Color.orange.opacity(0.3))
                .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                .interpolationMethod(.catmullRom)
            }
            .chartYScale(domain: 1...5)
            .chartYAxis {
                AxisMarks(values: [1, 2, 3, 4, 5]) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let v = value.as(Int.self) {
                            Text(energyLabel(v))
                                .font(.caption2)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                }
            }
            .frame(height: 140)

            Text(String(localized: "stimmung.energy.hint", defaultValue: "Nur geloggte Check-in Tage werden angezeigt."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.top, 4)
        }
    }

    // MARK: - Sleep Quality Chart

    private var sleepQualityChartSection: some View {
        stimmungSection(
            title: String(localized: "stimmung.sleep.title", defaultValue: "Schlafqualität (letzte 28 Tage)")
        ) {
            Chart(last28Records) { record in
                BarMark(
                    x: .value("Datum", record.date, unit: .day),
                    y: .value("Schlaf", record.data.sleepQuality)
                )
                .foregroundStyle(sleepColor(record.data.sleepQuality).gradient)
                .cornerRadius(3)
            }
            .chartYScale(domain: 1...5)
            .chartYAxis {
                AxisMarks(values: [1, 3, 5]) { value in
                    AxisGridLine()
                    AxisValueLabel {
                        if let v = value.as(Int.self) {
                            Text(sleepLabel(v))
                                .font(.caption2)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                    AxisGridLine()
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                }
            }
            .frame(height: 120)
        }
    }

    // MARK: - Mood Summary

    private var moodRows: [(mood: Mood, count: Int)] {
        let moodCounts = last28Records.compactMap { $0.data.mood }
        let grouped = Dictionary(grouping: moodCounts, by: { $0 })
        return grouped.map { (mood: $0.key, count: $0.value.count) }
            .sorted { $0.count > $1.count }
    }

    private var moodSummarySection: some View {
        stimmungSection(
            title: String(localized: "stimmung.mood.title", defaultValue: "Stimmungen")
        ) {
            VStack(spacing: 8) {
                ForEach(moodRows, id: \.mood) { row in
                    HStack {
                        Text(row.mood.localizedName)
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Text(String(format: String(localized: "stimmung.mood.count", defaultValue: "%d ×"), row.count))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    if row.mood != moodRows.last?.mood {
                        Divider()
                    }
                }
            }
        }
    }

    // MARK: - No Data

    private var noDataView: some View {
        ContentUnavailableView(
            String(localized: "stimmung.noData.title", defaultValue: "Noch zu wenig Check-in Daten"),
            systemImage: "face.smiling",
            description: Text(
                String(
                    localized: "stimmung.noData.body",
                    defaultValue: "Mach mindestens 3 Morning Check-ins um deinen Stimmungsverlauf zu sehen."
                )
            )
        )
        .padding(.vertical, 24)
    }

    // MARK: - Data Source Footer

    private var dataSourceFooter: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.shield")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 1)
            Text(
                String(
                    format: String(
                        localized: "stimmung.footer",
                        defaultValue: "Basiert auf deinen %d Morning Check-ins der letzten 28 Tage. Nur was du geloggt hast wird angezeigt."
                    ),
                    last28Records.count
                )
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Helpers

    private func energyColor(_ level: Int) -> Color {
        switch level {
        case 1, 2: return .red
        case 3:    return .orange
        default:   return .green
        }
    }

    private func energyLabel(_ level: Int) -> String {
        switch level {
        case 1: return "Erschöpft"
        case 2: return "Müde"
        case 3: return "Ok"
        case 4: return "Gut"
        case 5: return "Top"
        default: return ""
        }
    }

    private func sleepColor(_ level: Int) -> Color {
        switch level {
        case 1, 2: return .red
        case 3:    return .orange
        default:   return .teal
        }
    }

    private func sleepLabel(_ level: Int) -> String {
        switch level {
        case 1: return "Schlecht"
        case 3: return "Ok"
        case 5: return "Gut"
        default: return ""
        }
    }
}

// MARK: - Section Helper

@ViewBuilder
private func stimmungSection<Content: View>(
    title: String,
    @ViewBuilder content: () -> Content
) -> some View {
    VStack(alignment: .leading, spacing: 10) {
        Text(title)
            .font(.headline.weight(.semibold))
        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.05), lineWidth: 1)
            }
    }
}
