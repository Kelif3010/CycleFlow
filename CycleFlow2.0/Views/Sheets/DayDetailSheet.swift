import Foundation
import SwiftData
import SwiftUI

struct DayDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let day: CalendarViewModel.CalendarDay
    let existingEntry: CycleEntry?
    let settings: CycleSettings
    let healthKitManager: HealthKitManager

    @Query(sort: \CycleEntry.date, order: .reverse) private var cycleEntries: [CycleEntry]
    @Query(sort: \WorkoutEntry.date, order: .reverse) private var workouts: [WorkoutEntry]

    @State private var draft = DayDetailDraft()
    @State private var savedDraft = DayDetailDraft()
    @State private var isSavingChanges = false
    @State private var showingFullPeriodSheet = false
    @State private var hasLoadedDraft = false

    private let periodTrackingReconciler = PeriodTrackingReconciler()

    var body: some View {
        SheetContainer(
            title: day.date.formatted(date: .complete, time: .omitted),
            subtitle: String(
                format: String(localized: "calendar.detail.cycleDay", defaultValue: "Zyklustag %lld"),
                locale: .current,
                day.cycleDay
            ),
            actionButtonTitle: String(localized: "sheet.save", defaultValue: "Speichern"),
            isActionDisabled: isSavingChanges,
            onAction: {
                try await savePrimaryAction()
                dismiss()
            },
            onCancel: {
                dismiss()
            }
        ) {
            phaseHero
            phaseTendencySection
            editableEntrySection

            if shouldShowForecastSection {
                forecastSection
            }

            if dayWorkouts.isEmpty == false {
                workoutReferenceSection
            }

            fullEditButton
        }
        .sheet(isPresented: $showingFullPeriodSheet) {
            PeriodLogSheet {
                draft.periodLogDraft(on: periodSheetDate)
            } onSave: { periodDraft in
                let updatedDraft = DayDetailDraft(periodLogDraft: periodDraft)
                try await persist(updatedDraft)
                draft = updatedDraft
                savedDraft = updatedDraft
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .onAppear {
            syncDraftIfNeeded()
        }
    }

    private var phaseHero: some View {
        HStack(spacing: 20) {
            PhaseBadge(phase: day.phase)
                .scaleEffect(1.2)

            VStack(alignment: .leading, spacing: 4) {
                Text(day.phase.localizedName)
                    .font(.title2.weight(.bold))
                Text(day.phase.localizedDescription)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(20)
        .background(day.phase.secondaryColor.opacity(0.3), in: RoundedRectangle(cornerRadius: 24))
    }

    private var phaseTendencySection: some View {
        PremiumSection {
            HStack(spacing: 20) {
                PhaseTendencyStat(
                    icon: "bolt.fill",
                    label: String(localized: "calendar.detail.energy", defaultValue: "Energie"),
                    level: day.phase.energyLabel,
                    color: .orange
                )
                PhaseTendencyStat(
                    icon: "figure.strengthtraining.traditional",
                    label: String(localized: "calendar.detail.strength", defaultValue: "Kraft"),
                    level: day.phase.strengthLabel,
                    color: .red
                )
            }

            Text(
                String(
                    localized: "calendar.detail.phaseTendency",
                    defaultValue: "Typische Phasen-Tendenz, keine persönliche Messung"
                )
            )
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var editableEntrySection: some View {
        PremiumSection(String(localized: "calendar.detail.log", defaultValue: "Eintrag")) {
            flowSection
            Divider()
            symptomsSection
            Divider()
            moodSection
            Divider()
            energySection
            Divider()
            notesSection
        }
    }

    private var flowSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(String(localized: "sheet.log.flow", defaultValue: "Blutung"), systemImage: "drop.fill")
                .font(.headline)
                .foregroundStyle(.red)

            FlowLayout(spacing: 8) {
                SelectionChip(
                    title: String(localized: "calendar.detail.noFlow", defaultValue: "Keine"),
                    isSelected: draft.flow == nil,
                    color: .secondary
                ) {
                    draft.flow = nil
                }

                ForEach(FlowIntensity.allCases) { intensity in
                    SelectionChip(
                        title: intensity.localizedName,
                        isSelected: draft.flow == intensity,
                        color: .red
                    ) {
                        draft.flow = intensity
                    }
                }
            }
        }
    }

    private var symptomsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "sheet.log.symptoms", defaultValue: "Symptome"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            FlowLayout(spacing: 8) {
                ForEach(Symptom.allCases) { symptom in
                    SelectionChip(
                        title: symptom.localizedName,
                        isSelected: draft.symptoms.contains(symptom),
                        color: .purple
                    ) {
                        if draft.symptoms.contains(symptom) {
                            draft.symptoms.remove(symptom)
                        } else {
                            draft.symptoms.insert(symptom)
                        }
                    }
                }
            }
        }
    }

    private var moodSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "sheet.log.mood", defaultValue: "Stimmung"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            FlowLayout(spacing: 8) {
                SelectionChip(
                    title: String(localized: "calendar.detail.noMood", defaultValue: "Keine"),
                    isSelected: draft.mood == nil,
                    color: .secondary
                ) {
                    draft.mood = nil
                }

                ForEach(Mood.allCases) { mood in
                    SelectionChip(
                        title: mood.localizedName,
                        isSelected: draft.mood == mood,
                        color: .blue
                    ) {
                        draft.mood = mood
                    }
                }
            }
        }
    }

    private var energySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "sheet.log.energy", defaultValue: "Energie"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            FlowLayout(spacing: 8) {
                SelectionChip(
                    title: String(localized: "calendar.detail.noEnergy", defaultValue: "Keine"),
                    isSelected: draft.energyLevel == nil,
                    color: .secondary
                ) {
                    draft.energyLevel = nil
                }

                ForEach(1...5, id: \.self) { level in
                    SelectionChip(
                        title: "\(level)",
                        isSelected: draft.energyLevel == level,
                        color: .orange
                    ) {
                        draft.energyLevel = level
                    }
                }
            }
        }
    }

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "sheet.log.notes", defaultValue: "Notizen"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            TextField(
                String(localized: "sheet.log.notesPlaceholder", defaultValue: "Wie fühlst du dich heute?"),
                text: $draft.notes,
                axis: .vertical
            )
            .lineLimit(3...6)
        }
    }

    private var forecastSection: some View {
        PremiumSection(String(localized: "calendar.detail.forecast", defaultValue: "Vorhersage")) {
            VStack(alignment: .leading, spacing: 12) {
                if day.isPredictedPeriodStart {
                    Label(
                        String(localized: "calendar.legend.period", defaultValue: "Erwartete Periode"),
                        systemImage: "calendar.badge.clock"
                    )
                    .foregroundStyle(.secondary)
                } else if day.isPredictedPeriodWindow {
                    Label(
                        String(localized: "calendar.detail.periodWindow", defaultValue: "Im erwarteten Periodenfenster"),
                        systemImage: "calendar"
                    )
                    .foregroundStyle(.secondary)
                }

                if day.isPredictedOvulation {
                    Label(
                        String(localized: "calendar.legend.ovulation", defaultValue: "Erwarteter Eisprung"),
                        systemImage: "star.fill"
                    )
                    .foregroundStyle(.purple)
                } else if day.isPredictedOvulationWindow {
                    Label(
                        String(localized: "calendar.detail.ovulationWindow", defaultValue: "Im erwarteten Ovulationsfenster"),
                        systemImage: "sparkles"
                    )
                    .foregroundStyle(.purple)
                }
            }
        }
    }

    private var workoutReferenceSection: some View {
        PremiumSection(
            String(
                localized: "calendar.detail.workoutReference",
                defaultValue: "Training an diesem Tag"
            )
        ) {
            ForEach(dayWorkouts, id: \.id) { workout in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "dumbbell.fill")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(day.phase.accentColor)
                            .padding(10)
                            .background(day.phase.accentColor.opacity(0.12), in: Circle())

                        VStack(alignment: .leading, spacing: 4) {
                            Text(localizedWorkoutType(for: workout))
                                .font(.headline)

                            Text(workoutDuration(for: workout))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()
                    }

                    FlowLayout(spacing: 8) {
                        if let rpe = workout.rpe {
                            WorkoutContextBadge(title: "RPE \(rpe)")
                        }

                        if workout.isPR {
                            WorkoutContextBadge(
                                title: String(localized: "calendar.detail.workoutPR", defaultValue: "PR")
                            )
                        }

                        if let feel = localizedWorkoutFeel(for: workout) {
                            WorkoutContextBadge(title: feel)
                        }
                    }

                    if let notes = workout.notes, notes.isEmpty == false {
                        Text(notes)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var fullEditButton: some View {
        Button {
            showingFullPeriodSheet = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "square.and.pencil")
                    .font(.headline.weight(.bold))

                VStack(alignment: .leading, spacing: 3) {
                    Text(
                        String(
                            localized: "calendar.detail.fullEditTitle",
                            defaultValue: "Vollständigen Eintrag bearbeiten"
                        )
                    )
                    .font(.headline)

                    Text(
                        String(
                            localized: "calendar.detail.fullEditBody",
                            defaultValue: "Öffnet den bekannten Perioden-Editor mit vorausgefüllten Werten."
                        )
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.tertiary)
            }
            .padding(AppDesign.Spacing.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.background, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.03), lineWidth: 1)
            }
        }
        .buttonStyle(ScaleButtonStyle())
    }

    private var shouldShowForecastSection: Bool {
        day.isPredictedPeriodStart ||
        day.isPredictedPeriodWindow ||
        day.isPredictedOvulation ||
        day.isPredictedOvulationWindow
    }

    private var currentEntry: CycleEntry? {
        let targetDate = normalizedDay

        if let entry = PeriodTrackingReconciler.entriesByDay(cycleEntries)[targetDate] {
            return entry
        }

        return existingEntry
    }

    private var dayWorkouts: [WorkoutEntry] {
        workouts.filter { Calendar.current.isDate($0.date, inSameDayAs: day.date) }
    }

    private var normalizedDay: Date {
        Calendar.current.startOfDay(for: day.date)
    }

    private var periodSheetDate: Date {
        min(day.date, Date())
    }

    private func syncDraftIfNeeded() {
        guard hasLoadedDraft == false else {
            return
        }

        let loadedDraft = DayDetailDraft(entry: currentEntry)
        draft = loadedDraft
        savedDraft = loadedDraft
        hasLoadedDraft = true
    }

    @MainActor
    private func savePrimaryAction() async throws {
        guard draft != savedDraft else {
            return
        }

        isSavingChanges = true
        defer { isSavingChanges = false }

        try await persist(draft)
        savedDraft = draft
    }

    @MainActor
    private func persist(_ draftToPersist: DayDetailDraft) async throws {
        var entryNeedingSync: CycleEntry?

        do {
            if draftToPersist.hasContent {
                entryNeedingSync = try periodTrackingReconciler.upsertEntry(
                    on: normalizedDay,
                    modelContext: modelContext
                ) { entry in
                    draftToPersist.apply(to: entry)
                }
            } else {
                let entriesForDay = try dayEntries()
                for entry in entriesForDay {
                    modelContext.delete(entry)
                }
            }
        } catch {
            throw DayDetailSaveError.entryUpdateFailed
        }

        let isNewCycle = periodTrackingReconciler.rebuildPredictionGroundTruth(
            settings: settings,
            modelContext: modelContext,
            triggeringDate: countsAsPeriodFlow(draftToPersist.flow) ? normalizedDay : nil,
            periodGapLimit: 2
        )

        do {
            try modelContext.save()
        } catch {
            modelContext.rollback()
            throw DayDetailSaveError.persistenceFailed
        }

        PredictionDebug.snapshot(
            source: "DayDetailSheet.save",
            settings: settings,
            records: currentRecords() ?? []
        )

        if let entryNeedingSync, entryNeedingSync.countsAsPeriodFlow {
            await healthKitManager.writeMenstrualFlowIfNeeded(
                entry: entryNeedingSync,
                isNewCycleStart: isNewCycle,
                enabled: settings.healthKitSyncEnabled
            )
        }
    }

    private func dayEntries() throws -> [CycleEntry] {
        let nextDay = Calendar.current.date(byAdding: .day, value: 1, to: normalizedDay) ?? normalizedDay
        let descriptor = FetchDescriptor<CycleEntry>(
            predicate: #Predicate<CycleEntry> { entry in
                entry.date >= normalizedDay && entry.date < nextDay
            },
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor)
    }

    private func countsAsPeriodFlow(_ flow: FlowIntensity?) -> Bool {
        guard let flow else {
            return false
        }

        return flow != .spotting
    }

    private func currentRecords() -> [CycleRecord]? {
        try? modelContext.fetch(
            FetchDescriptor<CycleRecord>(
                sortBy: [SortDescriptor(\.startDate, order: .reverse)]
            )
        )
    }

    private func localizedWorkoutType(for workout: WorkoutEntry) -> String {
        WorkoutType(rawValue: workout.workoutType)?.localizedName ?? workout.workoutType
    }

    private func localizedWorkoutFeel(for workout: WorkoutEntry) -> String? {
        guard let feelRaw = workout.feelRaw else {
            return nil
        }

        return WorkoutFeel(rawValue: feelRaw)?.localizedName ?? feelRaw
    }

    private func workoutDuration(for workout: WorkoutEntry) -> String {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute]
        formatter.unitsStyle = .short
        formatter.zeroFormattingBehavior = .dropAll
        return formatter.string(from: workout.durationSeconds) ?? "\(Int(workout.durationSeconds / 60)) min"
    }
}

private enum DayDetailSaveError: LocalizedError {
    case entryUpdateFailed
    case persistenceFailed

    var errorDescription: String? {
        switch self {
        case .entryUpdateFailed:
            return String(
                localized: "calendar.detail.period.entry.failed",
                defaultValue: "Der Tageseintrag konnte nicht vorbereitet werden. Bitte versuche es erneut."
            )
        case .persistenceFailed:
            return String(
                localized: "calendar.detail.period.save.failed",
                defaultValue: "Die Aenderung konnte nicht gespeichert werden. Bitte versuche es erneut."
            )
        }
    }
}

private struct PhaseTendencyStat: View {
    let icon: String
    let label: String
    let level: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(color)
                Text(level)
                    .font(.subheadline.weight(.bold))
            }

            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct WorkoutContextBadge: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.primary.opacity(0.05), in: Capsule())
    }
}

private struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = flow(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = flow(proposal: proposal, subviews: subviews)
        for (index, point) in result.points.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + point.x, y: bounds.minY + point.y),
                proposal: .unspecified
            )
        }
    }

    struct FlowResult {
        var size: CGSize
        var points: [CGPoint]
    }

    func flow(proposal: ProposedViewSize, subviews: Subviews) -> FlowResult {
        let maxWidth = proposal.width ?? .infinity
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var points: [CGPoint] = []

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentX + size.width > maxWidth {
                currentX = 0
                currentY += lineHeight + spacing
                lineHeight = 0
            }

            points.append(CGPoint(x: currentX, y: currentY))
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
        }

        return FlowResult(size: CGSize(width: maxWidth, height: currentY + lineHeight), points: points)
    }
}

private extension CyclePhase {
    var localizedDescription: String {
        switch self {
        case .menstruation:
            return String(localized: "phase.desc.menstruation", defaultValue: "Reinigung & Erneuerung")
        case .follicular:
            return String(localized: "phase.desc.follicular", defaultValue: "Energieaufbau")
        case .ovulation:
            return String(localized: "phase.desc.ovulation", defaultValue: "Maximale Energie")
        case .luteal:
            return String(localized: "phase.desc.luteal", defaultValue: "Regeneration & Fokus")
        }
    }
}
