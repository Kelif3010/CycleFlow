import SwiftUI
import SwiftData

struct DaySummarySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let day: CalendarViewModel.CalendarDay
    let settings: CycleSettings
    let healthKitManager: HealthKitManager

    @State private var showingPeriodLog = false
    @State private var showingCheckin = false

    private let periodTrackingReconciler = PeriodTrackingReconciler()

    @Query(sort: \CycleEntry.date, order: .reverse) private var allEntries: [CycleEntry]
    @Query(sort: \WorkoutEntry.date, order: .reverse) private var allWorkouts: [WorkoutEntry]
    @Query(sort: \DailyHealthContext.date, order: .reverse) private var allHealthContexts: [DailyHealthContext]

    private var cycleEntry: CycleEntry? {
        allEntries.first { Calendar.current.isDate($0.date, inSameDayAs: day.date) }
    }

    private var dayWorkouts: [WorkoutEntry] {
        allWorkouts.filter { Calendar.current.isDate($0.date, inSameDayAs: day.date) }
    }

    private var healthContext: DailyHealthContext? {
        allHealthContexts.first { Calendar.current.isDate($0.date, inSameDayAs: day.date) }
    }

    private var hasAnyData: Bool {
        cycleEntry != nil || !dayWorkouts.isEmpty || healthContext != nil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    phaseHero

                    if let context = healthContext {
                        healthSection(context: context)
                    }

                    if let entry = cycleEntry {
                        symptomsSection(entry: entry)
                    }

                    if !dayWorkouts.isEmpty {
                        trainingSection
                    }

                    if !hasAnyData {
                        noDataView
                    }

                    expertTip
                }
                .padding(AppDesign.Spacing.screenPadding)
                .padding(.bottom, 32)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle(day.date.formatted(.dateTime.day().month(.wide)))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 4) {
                        Button {
                            showingPeriodLog = true
                        } label: {
                            Label(String(localized: "common.period.log", defaultValue: "Periode loggen"), systemImage: "drop.fill")
                                .labelStyle(.iconOnly)
                                .foregroundStyle(CyclePhase.menstruation.accentColor)
                        }
                        Button {
                            showingCheckin = true
                        } label: {
                            Label(
                                String(localized: "day.summary.checkin", defaultValue: "Check-in"),
                                systemImage: "sun.horizon.fill"
                            )
                            .labelStyle(.iconOnly)
                        }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingPeriodLog) {
                let existingDraft = DayDetailDraft(entry: cycleEntry)
                let periodDate = min(day.date, Date())
                PeriodLogSheet {
                    existingDraft.periodLogDraft(on: periodDate)
                } onSave: { periodDraft in
                    let updatedDraft = DayDetailDraft(periodLogDraft: periodDraft)
                    try await persistPeriodLog(updatedDraft)
                }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showingCheckin) {
                MorningCheckinSheet(
                    phase: day.phase,
                    onSave: { _ in showingCheckin = false },
                    onSkip: { showingCheckin = false },
                    targetDate: day.date,
                    sleepContext: healthContext
                )
            }
        }
    }

    // MARK: - Persist

    @MainActor
    private func persistPeriodLog(_ draftToPersist: DayDetailDraft) async throws {
        let normalizedDay = Calendar.current.startOfDay(for: day.date)

        var entryNeedingSync: CycleEntry?
        if draftToPersist.hasContent {
            entryNeedingSync = try periodTrackingReconciler.upsertEntry(
                on: normalizedDay,
                modelContext: modelContext
            ) { entry in
                draftToPersist.apply(to: entry)
            }
        }

        let isNewCycle = periodTrackingReconciler.rebuildPredictionGroundTruth(
            settings: settings,
            modelContext: modelContext,
            triggeringDate: normalizedDay,
            periodGapLimit: 2
        )

        try modelContext.save()

        if let entryNeedingSync, entryNeedingSync.countsAsPeriodFlow {
            await healthKitManager.writeMenstrualFlowIfNeeded(
                entry: entryNeedingSync,
                isNewCycleStart: isNewCycle,
                enabled: settings.healthKitSyncEnabled
            )
        }
    }

    // MARK: - Phase Hero

    private var phaseHero: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(day.phase.localizedName)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(day.phase.accentColor)

                Text(
                    String(
                        format: String(localized: "calendar.detail.cycleDay", defaultValue: "Zyklustag %lld"),
                        day.cycleDay
                    )
                )
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                if day.hasTrackedFlow {
                    Label(
                        String(localized: "day.summary.period", defaultValue: "Periode"),
                        systemImage: "drop.fill"
                    )
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CyclePhase.menstruation.accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(CyclePhase.menstruation.accentColor.opacity(0.12), in: Capsule())
                }
                if day.hasPR {
                    Label("PR", systemImage: "trophy.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.yellow)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.yellow.opacity(0.12), in: Capsule())
                }
            }
        }
        .padding(20)
        .background(
            LinearGradient(
                colors: [
                    day.phase.accentColor.opacity(0.14),
                    day.phase.secondaryColor.opacity(0.60)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(day.phase.accentColor.opacity(0.14), lineWidth: 1)
        }
    }

    // MARK: - Health Section

    private func healthSection(context: DailyHealthContext) -> some View {
        summarySection(
            title: String(localized: "day.summary.health", defaultValue: "Energie & Schlaf")
        ) {
            VStack(alignment: .leading, spacing: 12) {
                if let sleep = context.sleepDurationHours {
                    let totalMinutes = max(Int((sleep * 60).rounded()), 0)
                    let h = totalMinutes / 60
                    let m = totalMinutes % 60

                    Text("\(h)h \(m)m")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(.primary)

                    HStack(spacing: 20) {
                        if let bedtime = context.sleepStartDate {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(String(localized: "today.recovery.bedtime", defaultValue: "Bettzeit"))
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                    .tracking(0.6)
                                Text(bedtime.formatted(date: .omitted, time: .shortened))
                                    .font(.subheadline.weight(.semibold))
                            }
                        }
                        if let wake = context.wakeUpDate {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(String(localized: "today.recovery.wakeTime", defaultValue: "Aufstehen"))
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                    .tracking(0.6)
                                Text(wake.formatted(date: .omitted, time: .shortened))
                                    .font(.subheadline.weight(.semibold))
                            }
                        }
                    }
                }

                if let hrv = context.heartRateVariability {
                    Divider()
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(String(format: "%.0f", hrv))
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .foregroundStyle(day.phase.accentColor)
                        Text("ms HRV")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }

                if let steps = context.stepCount {
                    HStack(spacing: 6) {
                        Image(systemName: "figure.walk")
                            .font(.caption.weight(.semibold))
                        Text(String(format: "%.0f", steps) + " " + String(localized: "day.summary.steps", defaultValue: "Schritte"))
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Symptoms Section

    private func symptomsSection(entry: CycleEntry) -> some View {
        summarySection(
            title: String(localized: "day.summary.symptoms", defaultValue: "Symptome & Stimmung")
        ) {
            VStack(alignment: .leading, spacing: 12) {
                if let energy = entry.energyLevel {
                    HStack(spacing: 6) {
                        ForEach(1...5, id: \.self) { i in
                            Circle()
                                .fill(i <= energy ? day.phase.accentColor : Color.primary.opacity(0.10))
                                .frame(width: 10, height: 10)
                        }
                        Text(String(localized: "day.summary.energy", defaultValue: "Energie"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(String(localized: "day.summary.energy", defaultValue: "Energie"))
                    .accessibilityValue("\(energy) von 5")
                }

                if let mood = entry.mood {
                    Label(mood.localizedName, systemImage: "face.smiling")
                        .font(.subheadline.weight(.medium))
                }

                let symptoms = entry.symptoms
                if !symptoms.isEmpty {
                    FlowLayout(spacing: 8) {
                        ForEach(symptoms) { symptom in
                            Text(symptom.localizedName)
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(day.phase.accentColor.opacity(0.10), in: Capsule())
                                .foregroundStyle(day.phase.accentColor)
                        }
                    }
                }

                if let notes = entry.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: - Training Section

    private var trainingSection: some View {
        summarySection(
            title: String(localized: "day.summary.training", defaultValue: "Training")
        ) {
            VStack(spacing: 10) {
                ForEach(dayWorkouts) { workout in
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(day.phase.accentColor.opacity(0.10))
                                .frame(width: 40, height: 40)
                            Image(systemName: "figure.run")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(day.phase.accentColor)
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(
                                workout.workoutType.isEmpty
                                    ? String(localized: "workout.type.unknown", defaultValue: "Training")
                                    : workout.workoutType
                            )
                            .font(.subheadline.weight(.semibold))

                            HStack(spacing: 6) {
                                let mins = Int((workout.durationSeconds / 60).rounded())
                                if mins > 0 {
                                    Text("\(mins) min")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                if let rpe = workout.rpe {
                                    Text("· RPE \(rpe)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                if workout.isPR {
                                    Label("PR", systemImage: "trophy.fill")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.yellow)
                                }
                            }
                        }

                        Spacer(minLength: 0)
                    }
                }
            }
        }
    }

    // MARK: - No Data

    private var noDataView: some View {
        ContentUnavailableView(
            String(localized: "day.summary.noData.title", defaultValue: "Kein Log für diesen Tag"),
            systemImage: "calendar.badge.minus",
            description: Text(
                String(
                    localized: "day.summary.noData.body",
                    defaultValue: "Für diesen Tag wurden keine Symptome, kein Training und keine Health-Daten gespeichert."
                )
            )
        )
        .padding(.vertical, 12)
    }

    // MARK: - Expert Tip

    private var expertTip: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "lightbulb.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(day.phase.accentColor.opacity(0.6))
                .padding(.top, 1)

            Text(day.phase.gymTip)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Section Helper

@ViewBuilder
private func summarySection<Content: View>(
    title: String,
    @ViewBuilder content: () -> Content
) -> some View {
    VStack(alignment: .leading, spacing: 10) {
        Text(title)
            .font(.headline.weight(.semibold))

        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                AppDesign.Palette.cardBackground,
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.05), lineWidth: 1)
            }
    }
}
