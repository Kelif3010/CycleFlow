import SwiftUI

struct ClueImportPreviewSheet: View {
    let preview: ClueDataImporter.ImportPreview
    let onImport: () -> Void
    let onClose: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(String(localized: "settings.clueImport.preview.title"))
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                        Text(summary)
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }

                    summaryCard

                    if preview.importableCount > 0 {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(String(localized: "settings.clueImport.preview.entries"))
                                .font(.headline)

                            ForEach(Array(preview.candidates.prefix(5))) { candidate in
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        Text(candidate.date, format: .dateTime.day().month(.wide).year())
                                        Spacer()
                                        Text(actionTitle(for: candidate.action))
                                            .font(.footnote.weight(.semibold))
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 8)
                                            .background(.thinMaterial, in: Capsule())
                                    }

                                    Text(detailText(for: candidate))
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(16)
                                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            }

                            if preview.importableCount > 5 {
                                Text(
                                    String(
                                        format: String(localized: "settings.importPreview.more"),
                                        locale: .current,
                                        preview.importableCount - 5
                                    )
                                )
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .padding(20)
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 12) {
                    if preview.importableCount > 0 {
                        Button(action: onImport) {
                            Text(String(localized: "settings.clueImport.preview.confirm"))
                                .fontWeight(.semibold)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .foregroundStyle(.white)
                        }
                    }

                    Button(action: onClose) {
                        Text(String(localized: "sheet.log.cancel"))
                            .fontWeight(.medium)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 8)
                .background(.ultraThinMaterial)
            }
            .navigationTitle(String(localized: "settings.clueImport.preview.navigation"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var summary: String {
        if preview.importableCount == 0 {
            return String(localized: "settings.clueImport.preview.empty")
        }

        return String(
            format: String(localized: "settings.clueImport.preview.summary"),
            locale: .current,
            preview.importableCount,
            preview.createCount,
            preview.updateCount
        )
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            ClueSummaryLine(
                title: String(localized: "settings.importPreview.range"),
                value: dateRangeValue
            )
            ClueSummaryLine(
                title: String(localized: "settings.importPreview.lastPeriod"),
                value: lastPeriodValue
            )
            ClueSummaryLine(
                title: String(localized: "settings.clueImport.preview.records"),
                value: "\(preview.recordCandidates.count)"
            )
            ClueSummaryLine(
                title: String(localized: "settings.clueImport.preview.supported"),
                value: "\(preview.supportedMeasurementCount)"
            )
            ClueSummaryLine(
                title: String(localized: "settings.clueImport.preview.ignored"),
                value: "\(preview.ignoredMeasurementCount)"
            )
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var dateRangeValue: String {
        guard let earliestDate = preview.earliestDate,
              let latestDate = preview.latestDate else {
            return String(localized: "settings.importPreview.none")
        }

        return "\(earliestDate.formatted(dateFormat)) - \(latestDate.formatted(dateFormat))"
    }

    private var lastPeriodValue: String {
        guard let suggestedLastPeriodStart = preview.suggestedLastPeriodStart else {
            return String(localized: "settings.importPreview.none")
        }

        return suggestedLastPeriodStart.formatted(dateFormat)
    }

    private var dateFormat: Date.FormatStyle {
        .dateTime.day().month(.abbreviated).year()
    }

    private func actionTitle(for action: ClueDataImporter.ImportAction) -> String {
        switch action {
        case .create:
            String(localized: "settings.clueImport.preview.actionCreate")
        case .update:
            String(localized: "settings.clueImport.preview.actionUpdate")
        }
    }

    private func detailText(for candidate: ClueDataImporter.EntryCandidate) -> String {
        var parts: [String] = []

        if let flow = candidate.flow {
            parts.append(flow.localizedName)
        }

        if candidate.symptoms.isEmpty == false {
            parts.append(candidate.symptoms.map(\.localizedName).joined(separator: ", "))
        }

        if let mood = candidate.mood {
            parts.append(mood.localizedName)
        }

        if let energyLevel = candidate.energyLevel {
            parts.append(
                String(
                    format: String(localized: "settings.clueImport.preview.energy"),
                    locale: .current,
                    energyLevel
                )
            )
        }

        if candidate.notes.isEmpty == false {
            parts.append(candidate.notes.joined(separator: ", "))
        }

        return parts.isEmpty
            ? String(localized: "settings.clueImport.preview.noDetails")
            : parts.joined(separator: " • ")
    }
}

private struct ClueSummaryLine: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}
