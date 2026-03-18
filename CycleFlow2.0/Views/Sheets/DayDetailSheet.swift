import SwiftUI
import SwiftData

struct DayDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let day: CalendarViewModel.CalendarDay
    let existingEntry: CycleEntry?
    let settings: CycleSettings
    let allEntries: [CycleEntry]
    let healthKitManager: HealthKitManager

    @State private var isUpdatingPeriod = false
    private let periodTrackingReconciler = PeriodTrackingReconciler()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        PhaseBadge(phase: day.phase)
                        Text(day.date, format: .dateTime.weekday(.wide).day().month(.wide))
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .accessibilityAddTraits(.isHeader)
                        Text(String(format: String(localized: "calendar.detail.cycleDay"), locale: .current, day.cycleDay))
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)

                    VStack(alignment: .leading, spacing: 12) {
                        DetailRow(title: String(localized: "calendar.detail.phase"), value: day.phase.localizedName)
                        DetailRow(title: String(localized: "calendar.detail.energy"), value: "\(day.phase.energyScore)%")
                        DetailRow(title: String(localized: "calendar.detail.strength"), value: "\(day.phase.strengthScore)%")
                    }
                    .padding(20)
                    .background(day.phase.secondaryColor.opacity(0.9), in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "calendar.detail.periodSection"))
                            .font(.headline)

                        DetailRow(
                            title: String(localized: "calendar.detail.periodStatus"),
                            value: hasTrackedPeriod
                                ? String(localized: "calendar.detail.periodTracked")
                                : String(localized: "calendar.detail.periodNotTracked")
                        )

                        Button(role: hasTrackedPeriod ? .destructive : nil) {
                            Task {
                                await togglePeriod()
                            }
                        } label: {
                            HStack {
                                Image(systemName: hasTrackedPeriod ? "minus.circle.fill" : "plus.circle.fill")
                                Text(
                                    hasTrackedPeriod
                                        ? String(localized: "calendar.detail.removePeriod")
                                        : String(localized: "calendar.detail.addPeriod")
                                )
                                Spacer()
                            }
                            .font(.headline)
                            .foregroundStyle(hasTrackedPeriod ? Color.red : .white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(
                                hasTrackedPeriod
                                    ? Color.red.opacity(0.10)
                                    : day.phase.accentColor,
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(isUpdatingPeriod)
                    }
                    .padding(20)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    if day.isPredictedPeriodStart || day.isPredictedOvulation {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(String(localized: "calendar.detail.forecast"))
                                .font(.headline)

                            if day.isPredictedPeriodStart {
                                Text(String(localized: "calendar.legend.period"))
                                    .foregroundStyle(.secondary)
                            }

                            if day.isPredictedOvulation {
                                Text(String(localized: "calendar.legend.ovulation"))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(20)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    }
                }
                .padding(20)
            }
            .navigationTitle(String(localized: "calendar.detail.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "sheet.log.cancel")) {
                        dismiss()
                    }
                }
            }
        }
    }

    private var hasTrackedPeriod: Bool {
        existingEntry?.flow != nil
    }

    @MainActor
    private func togglePeriod() async {
        guard isUpdatingPeriod == false else {
            return
        }

        isUpdatingPeriod = true
        let calendar = Calendar.current
        let targetDate = calendar.startOfDay(for: day.date)
        let wasTracked = hasTrackedPeriod

        if let existingEntry {
            if existingEntry.flow != nil {
                existingEntry.flow = nil
                existingEntry.updatedAt = Date()

                if shouldDeleteEntry(existingEntry) {
                    modelContext.delete(existingEntry)
                }
            } else {
                existingEntry.flow = .medium
                existingEntry.updatedAt = Date()
                await healthKitManager.writeMenstrualFlowIfNeeded(entry: existingEntry, enabled: settings.healthKitSyncEnabled)
                reconcileRecords(for: existingEntry)
            }
        } else {
            if let entry = upsertPeriodEntry(on: targetDate) {
                await healthKitManager.writeMenstrualFlowIfNeeded(entry: entry, enabled: settings.healthKitSyncEnabled)
                reconcileRecords(for: entry)
            }
        }

        if wasTracked {
            updateLastPeriodStart(excludingDate: targetDate, insertedDate: nil)
        }
        try? modelContext.save()
        isUpdatingPeriod = false
        dismiss()
    }

    private func upsertPeriodEntry(on targetDate: Date) -> CycleEntry? {
        do {
            return try periodTrackingReconciler.upsertEntry(
                on: targetDate,
                modelContext: modelContext
            ) { entry in
                entry.flow = .medium
            }
        } catch {
            return nil
        }
    }

    private func reconcileRecords(for entry: CycleEntry) {
        let descriptor = FetchDescriptor<CycleRecord>(
            sortBy: [SortDescriptor(\.startDate, order: .reverse)]
        )
        let records = (try? modelContext.fetch(descriptor)) ?? []

        periodTrackingReconciler.reconcileManualRecordState(
            for: entry,
            settings: settings,
            records: records,
            modelContext: modelContext
        )
    }

    private func updateLastPeriodStart(excludingDate: Date?, insertedDate: Date?) {
        let calendar = Calendar.current

        var flowDates = allEntries.compactMap { entry -> Date? in
            guard entry.flow != nil else { return nil }
            let normalized = calendar.startOfDay(for: entry.date)
            if let excludingDate, calendar.isDate(normalized, inSameDayAs: excludingDate) {
                return nil
            }
            return normalized
        }

        if let insertedDate {
            flowDates.append(insertedDate)
        }

        let sortedDates = flowDates.sorted()
        guard !sortedDates.isEmpty else { return }

        var latestRunStart = sortedDates[0]
        var currentRunStart = sortedDates[0]
        var previousDate = sortedDates[0]

        for date in sortedDates.dropFirst() {
            let gap = calendar.dateComponents([.day], from: previousDate, to: date).day ?? 0
            if gap > 2 {
                currentRunStart = date
            }
            latestRunStart = currentRunStart
            previousDate = date
        }

        settings.lastPeriodStartDate = latestRunStart
    }

    private func shouldDeleteEntry(_ entry: CycleEntry) -> Bool {
        entry.flow == nil &&
        entry.symptoms.isEmpty &&
        entry.mood == nil &&
        entry.energyLevel == nil &&
        (entry.notes?.isEmpty ?? true)
    }
}

private struct DetailRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}
