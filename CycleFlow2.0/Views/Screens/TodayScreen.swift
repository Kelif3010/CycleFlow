import SwiftUI
import SwiftData

struct TodayScreen: View {
    @Environment(\.modelContext) private var modelContext

    let settings: CycleSettings
    let records: [CycleRecord]
    let entries: [CycleEntry]
    let healthKitManager: HealthKitManager
    let onShowSettings: () -> Void

    @Query(sort: \WorkoutEntry.date, order: .reverse) private var workouts: [WorkoutEntry]
    @Query(sort: \BodyMetric.date, order: .reverse) private var metrics: [BodyMetric]
    @Query(sort: \DailyHealthContext.date, order: .reverse) private var dailyHealthContexts: [DailyHealthContext]

    @State private var viewModel = TodayViewModel()
    @State private var selectedPhase: CyclePhase?
    @State private var showingCheckin = false
    @State private var showingWorkoutHistory = false
    @State private var checkinDismissedThisSession = false
    @State private var feedbackDismissedThisSession = false

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    // Hero — vollbreit, kein horizontales Padding
                    heroSection

                    // Restlicher Inhalt — mit Padding
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.sectionSpacing) {

                        // Check-in Pille (nur vor 10 Uhr morgens)
                        if shouldShowCheckinPill {
                            CheckInPill(phase: viewModel.currentPhase) {
                                showingCheckin = true
                            }
                            .premiumEntrance(delay: 0.04)
                        }

                        // Haupt-Karussell
                        TodayRecommendationCarousel(
                            phase: viewModel.currentPhase,
                            cycleDay: viewModel.cycleDay,
                            nutritionRecommendation: viewModel.nutritionRecommendation,
                            recoveryDetailData: viewModel.recoveryDetailData,
                            dailyDecision: viewModel.dailyDecision,
                            healthContext: todayHealthContext,
                            checkin: MorningCheckinViewModel.todaysData(),
                            settings: settings,
                            records: records
                        )
                        .premiumEntrance(delay: 0.06)

                        // Feedback (nur abends, nach Training)
                        if let workout = todayFeedbackWorkout, !feedbackDismissedThisSession {
                            feedbackCard(for: workout)
                                .premiumEntrance(delay: 0.08)
                        }

                        // Körpergewicht-Kontext
                        if let weightSummary = viewModel.weightSummary {
                            BodyWeightContextCard(summary: weightSummary)
                                .premiumEntrance(delay: 0.10)
                        }

                        // Workout-Pill-Tags (kompakte horizontale Anzeige)
                        if !workouts.isEmpty {
                            workoutPillSection
                                .premiumEntrance(delay: 0.12)
                        }

                        // Eine Kontext-Sektion — phasenabhängig
                        contextSection
                            .premiumEntrance(delay: 0.15)
                    }
                    .padding(.horizontal, AppDesign.Spacing.screenPadding)
                    .padding(.top, 20)
                    .padding(.bottom, 40)
                }
            }
            .background(AppDesign.Palette.screenBackground)
            .refreshable { await synchronizeHealthData() }
            .safeAreaInset(edge: .top, spacing: 0) { topBar }
            .toolbar(.hidden, for: .navigationBar)
        }
        .task(id: refreshKey) {
            PredictionDebug.event(
                "today.task.triggered",
                metadata: [
                    "refreshKey": "\(refreshKey)",
                    "records": "\(records.count)",
                    "entries": "\(entries.count)",
                    "workouts": "\(workouts.count)",
                    "metrics": "\(metrics.count)",
                    "dailyHealthContexts": "\(dailyHealthContexts.count)",
                ],
                logger: PredictionLog.lifecycle
            )
            PredictionDebug.measure("TodayScreen.task") {
                viewModel.update(
                    settings: settings,
                    records: records,
                    entries: entries,
                    workouts: workouts,
                    metrics: metrics,
                    dailyHealthContexts: dailyHealthContexts
                )
            }
            let snapshot = await healthKitManager.fetchRecoverySnapshot(
                settings: settings,
                records: records
            )
            viewModel.applyRecoverySnapshot(
                snapshot,
                workouts: workouts,
                metrics: metrics,
                records: records,
                dailyHealthContexts: dailyHealthContexts
            )
            PredictionDebug.event(
                "today.task.completed",
                metadata: [
                    "refreshKey": "\(refreshKey)",
                    "snapshot": snapshot == nil ? "missing" : "available",
                    "phase": viewModel.currentPhase.rawValue,
                    "cycleDay": "\(viewModel.cycleDay)",
                ],
                logger: PredictionLog.lifecycle,
                level: .info
            )
        }
        .sheet(isPresented: $showingWorkoutHistory) {
            WorkoutHistorySheet(lastCycleStart: settings.lastPeriodStartDate)
        }
        .sheet(item: $selectedPhase) { phase in
            PhaseDetailSheet(
                phase: phase,
                rangeLabel: phaseRangeLabel(for: phase),
                isCurrentPhase: phase == viewModel.currentPhase
            )
        }
        .sheet(isPresented: $showingCheckin) {
            MorningCheckinSheet(
                phase: viewModel.currentPhase,
                onSave: { _ in
                    viewModel.applyCheckin(
                        workouts: workouts,
                        metrics: metrics,
                        records: records,
                        dailyHealthContexts: dailyHealthContexts
                    )
                },
                onSkip: { checkinDismissedThisSession = true },
                sleepContext: todayHealthContext
            )
        }
        .onAppear {
            PredictionDebug.counter("TodayScreen.appear")
            PredictionDebug.event("today.screen.appear", metadata: ["refreshKey": "\(refreshKey)"], logger: PredictionLog.lifecycle, level: .info)
            AnalyticsService.shared.trackTodayOpened()
            applyPendingFeedbackIfNeeded()
        }
        .predictionDebugRenderProbe("TodayScreen")
    }

    // MARK: - Top Bar (transparent, floats über Hero)

    private var topBar: some View {
        HStack(alignment: .center, spacing: 12) {
            // Heutiges Datum
            Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(.primary.opacity(0.70))

            Spacer()

            // Winziger Sync-Indikator (nur beim aktiven Sync sichtbar)
            if healthKitManager.dailyHealthSyncStatus.isVisible {
                ProgressView()
                    .progressViewStyle(.circular)
                    .tint(viewModel.currentPhase.accentColor)
                    .scaleEffect(0.65)
                    .transition(.opacity.combined(with: .scale))
            }

            // Settings
            Button { onShowSettings() } label: {
                Image(systemName: "person.circle.fill")
                    .font(.system(size: 26, weight: .medium))
                    .foregroundStyle(viewModel.currentPhase.accentColor)
                    .shadow(color: .black.opacity(0.12), radius: 4, y: 2)
            }
            .buttonStyle(ScaleButtonStyle())
            .accessibilityLabel(String(localized: "today.settingsButton", defaultValue: "Einstellungen"))
        }
        .padding(.horizontal, AppDesign.Spacing.screenPadding)
        .padding(.top, 14)
        .padding(.bottom, 8)
        .background(.ultraThinMaterial.opacity(0.001)) // transparent
    }

    // MARK: - Hero Section (vollbreite Anzeige)

    private var heroSection: some View {
        TodayHeroView(
            phase: viewModel.currentPhase,
            cycleDay: viewModel.cycleDay,
            cycleLength: viewModel.cycleLength,
            periodDuration: viewModel.periodDuration,
            isInPowerWindow: viewModel.isInPowerWindow,
            focusLabel: heroFocusLabel
        )
        .onTapGesture { selectedPhase = viewModel.currentPhase }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            "\(viewModel.currentPhase.localizedName), \(String(localized: "today.hero.accessibility")) \(viewModel.cycleDay)"
        )
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { selectedPhase = viewModel.currentPhase }
    }

    private var heroFocusLabel: String? {
        viewModel.dailyDecision?.kind.localizedTitle
    }

    // MARK: - Check-in Pille

    private var shouldShowCheckinPill: Bool {
        guard viewModel.shouldShowCheckin && !checkinDismissedThisSession else { return false }
        let hour = Calendar.current.component(.hour, from: .now)
        return hour < 10
    }

    // MARK: - Workout Pill Section

    private var workoutPillSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(String(localized: "today.recentWorkouts.title", defaultValue: "Letzte Aktivität"))
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.6)

                Spacer()

                Button { showingWorkoutHistory = true } label: {
                    Text(String(localized: "today.recentWorkouts.showAll", defaultValue: "Alle"))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(viewModel.currentPhase.accentColor)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "today.recentWorkouts.showAll", defaultValue: "Alle"))
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(workouts.prefix(5))) { workout in
                        Button { showingWorkoutHistory = true } label: {
                            WorkoutPillTag(workout: workout)
                        }
                        .buttonStyle(.plain)
                    }
                    if workouts.count > 5 {
                        Text("+\(workouts.count - 5)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(.thinMaterial, in: Capsule())
                    }
                }
            }
            .scrollClipDisabled()
        }
        .accessibilityElement(children: .contain)
    }

    // MARK: - Kontext-Sektion (eine pro Phase)

    @ViewBuilder
    private var contextSection: some View {
        switch viewModel.currentPhase {
        case .menstruation:
            // Recovery-Metriken in der Menstruation am relevantesten
            metricsSection
        case .follicular:
            // Ernährungs-Tipp in der Aufbauphase
            NutritionTipCard(
                phase: viewModel.currentPhase,
                recommendation: viewModel.nutritionRecommendation
            )
        case .ovulation:
            // Performance-Statistiken am Peak
            quickStats
        case .luteal:
            // Ernährungs-Tipp (PMS-Prävention) in der Lutealphase
            NutritionTipCard(
                phase: viewModel.currentPhase,
                recommendation: viewModel.nutritionRecommendation
            )
        }
    }

    // MARK: - Feedback Card (abends)

    @ViewBuilder
    private func feedbackCard(for workout: WorkoutEntry) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "feedback.card.title", defaultValue: "Training bewertet?"))
                        .font(.subheadline.weight(.semibold))
                    Text(String(localized: "feedback.card.subtitle", defaultValue: "War die Empfehlung passend?"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button { feedbackDismissedThisSession = true } label: {
                    Image(systemName: "xmark")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                        .padding(8)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "checkin.skip", defaultValue: "Überspringen"))
            }

            HStack(spacing: 8) {
                ForEach(DecisionFeedbackKind.allCases) { kind in
                    Button {
                        workout.decisionFeedback = kind
                        try? modelContext.save()
                        feedbackDismissedThisSession = true
                        viewModel.update(
                            settings: settings,
                            records: records,
                            entries: entries,
                            workouts: workouts,
                            metrics: metrics,
                            dailyHealthContexts: dailyHealthContexts
                        )
                    } label: {
                        Label(kind.localizedName, systemImage: kind.icon)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(AppDesign.Palette.cardBackground, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    // MARK: - Metriken-Sektion

    private var metricsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "today.metrics"))
                .font(.title3.weight(.semibold))
            MetricBar(
                title: String(localized: "today.energy"),
                value: viewModel.currentPhase.energyScore,
                accentColor: viewModel.currentPhase.accentColor
            )
            MetricBar(
                title: String(localized: "today.strength"),
                value: viewModel.currentPhase.strengthScore,
                accentColor: viewModel.currentPhase.secondaryColor
            )
        }
        .padding(AppDesign.Spacing.cardPadding)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.03), lineWidth: 1)
        }
    }

    // MARK: - Quick Stats

    private var quickStats: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "today.quickStats"))
                .font(.title3.weight(.semibold))
            HStack(spacing: 12) {
                QuickStatCard(
                    title: String(localized: "today.untilPeriod"),
                    value: "\(viewModel.daysUntilPeriod)",
                    detail: String(localized: "today.days")
                )
                QuickStatCard(
                    title: String(localized: "today.untilOvulation"),
                    value: "\(viewModel.daysUntilOvulation)",
                    detail: String(localized: "today.days")
                )
                QuickStatCard(
                    title: String(localized: "today.confidence"),
                    value: viewModel.confidenceLevel.localizedDescription,
                    detail: viewModel.currentPhase.localizedName
                )
            }
        }
    }

    // MARK: - Hilfsfunktionen (unverändert)

    private var todayFeedbackWorkout: WorkoutEntry? {
        let hour = Calendar.current.component(.hour, from: .now)
        guard hour >= 17, hour < 23 else { return nil }
        let today = Calendar.current.startOfDay(for: .now)
        return workouts.first(where: {
            Calendar.current.startOfDay(for: $0.date) == today && $0.decisionFeedback == nil
        })
    }

    private var todayHealthContext: DailyHealthContext? {
        let today = Calendar.current.startOfDay(for: .now)
        return dailyHealthContexts.first(where: {
            Calendar.current.startOfDay(for: $0.date) == today
        })
    }

    private var refreshKey: Int {
        var hasher = Hasher()
        hasher.combine(settings.dataIntegritySignature)
        combineRecords(into: &hasher)
        combineEntries(into: &hasher)
        combineWorkouts(into: &hasher)
        combineMetrics(into: &hasher)
        combineDailyHealthContexts(into: &hasher)
        return hasher.finalize()
    }

    private func combineRecords(into hasher: inout Hasher) {
        hasher.combine(records.count)
        for record in records { hasher.combine(record.predictionStateSignature) }
    }

    private func combineEntries(into hasher: inout Hasher) {
        hasher.combine(entries.count)
        for entry in entries { hasher.combine(entry.predictionStateSignature) }
    }

    private func combineWorkouts(into hasher: inout Hasher) {
        hasher.combine(workouts.count)
        for workout in workouts {
            hasher.combine(workout.id)
            hasher.combine(workout.date.timeIntervalSinceReferenceDate)
            hasher.combine(workout.durationSeconds)
            hasher.combine(workout.rpe)
            hasher.combine(workout.isPR)
        }
    }

    private func combineMetrics(into hasher: inout Hasher) {
        hasher.combine(metrics.count)
        for metric in metrics {
            hasher.combine(metric.id)
            hasher.combine(metric.date.timeIntervalSinceReferenceDate)
            hasher.combine(metric.weight)
            hasher.combine(metric.isBloated)
            hasher.combine(metric.healthKitUUID)
            hasher.combine(metric.sourceRaw)
        }
    }

    private func combineDailyHealthContexts(into hasher: inout Hasher) {
        hasher.combine(dailyHealthContexts.count)
        for context in dailyHealthContexts.prefix(21) {
            hasher.combine(context.id)
            hasher.combine(context.date.timeIntervalSinceReferenceDate)
            hasher.combine(context.sleepDurationHours)
            hasher.combine(context.sleepConsistencyScore)
            hasher.combine(context.restingHeartRate)
            hasher.combine(context.heartRateVariability)
            hasher.combine(context.stepCount)
            hasher.combine(context.walkingRunningDistanceKilometers)
            hasher.combine(context.activeEnergyKilocalories)
            hasher.combine(context.updatedAt.timeIntervalSinceReferenceDate)
        }
    }

    private func phaseRangeLabel(for phase: CyclePhase) -> String {
        let days = phaseDays()
        guard let phaseDays = days[phase], let first = phaseDays.first, let last = phaseDays.last else { return "T-" }
        return first == last ? "T\(first)" : "T\(first)-\(last)"
    }

    private func phaseDays() -> [CyclePhase: [Int]] {
        var grouped: [CyclePhase: [Int]] = [:]
        for day in 1...viewModel.cycleLength {
            let phase = CycleCalculator().phase(cycleDay: day, periodDuration: viewModel.periodDuration, cycleLength: viewModel.cycleLength)
            grouped[phase, default: []].append(day)
        }
        return grouped
    }

    @MainActor
    private func synchronizeHealthData() async {
        await healthKitManager.requestAuthorizationIfNeeded()
        _ = await healthKitManager.importWorkouts(modelContext: modelContext, settings: settings, records: records, existingWorkouts: workouts)
        let syncResult = await healthKitManager.synchronizeDailyHealthContextsWithVisibleProgress(modelContext: modelContext, settings: settings, records: records)
        let resolvedContexts = syncResult.contexts.isEmpty ? dailyHealthContexts : syncResult.contexts
        let resolvedWorkouts = currentWorkouts()
        viewModel.update(settings: settings, records: records, entries: entries, workouts: resolvedWorkouts, metrics: metrics, dailyHealthContexts: resolvedContexts)
        viewModel.applyRecoverySnapshot(syncResult.snapshot, workouts: resolvedWorkouts, metrics: metrics, records: records, dailyHealthContexts: resolvedContexts)
    }

    private func currentWorkouts() -> [WorkoutEntry] {
        (try? modelContext.fetch(FetchDescriptor<WorkoutEntry>(sortBy: [SortDescriptor(\.date, order: .reverse)]))) ?? workouts
    }

    @MainActor
    private func applyPendingFeedbackIfNeeded() {
        guard let kind = NotificationManager.shared.pendingFeedbackKind else { return }
        NotificationManager.shared.pendingFeedbackKind = nil
        guard let workout = todayFeedbackWorkout else { return }
        workout.decisionFeedback = kind
        try? modelContext.save()
        feedbackDismissedThisSession = true
    }
}

// MARK: - Check-in Pille

private struct CheckInPill: View {
    let phase: CyclePhase
    let onTap: () -> Void

    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(phase.accentColor.opacity(0.15))
                        .frame(width: 36, height: 36)
                    Circle()
                        .fill(phase.accentColor)
                        .frame(width: 9, height: 9)
                        .scaleEffect(pulse ? 1.35 : 1.0)
                }

                Text(String(localized: "checkin.pill.title", defaultValue: "Wie geht es dir heute?"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(phase.accentColor.opacity(0.20), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(String(localized: "checkin.pill.title", defaultValue: "Wie geht es dir heute?"))
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

// MARK: - Workout Pill Tag

private struct WorkoutPillTag: View {
    let workout: WorkoutEntry

    private var durationMinutes: Int { Int(workout.durationSeconds / 60) }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: workout.sfSymbol)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(workout.phase.accentColor)

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 4) {
                    Text(workout.displayName)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                    if workout.isPR {
                        Text("PR")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 2)
                            .background(workout.phase.accentColor, in: Capsule())
                    }
                }
                if durationMinutes > 0 {
                    Text("\(durationMinutes) Min")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(workout.phase.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(workout.displayName), \(durationMinutes) Minuten")
    }
}

// MARK: - Quick Stat Card

private struct QuickStatCard: View {
    let title: String
    let value: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline.weight(.bold))
                .lineLimit(2)
                .minimumScaleFactor(0.75)
            Text(detail)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

// MARK: - Phase Detail Sheet (unverändert)

private struct PhaseDetailSheet: View {
    @Environment(\.dismiss) private var dismiss

    let phase: CyclePhase
    let rangeLabel: String
    let isCurrentPhase: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            PhaseBadge(phase: phase)
                            if isCurrentPhase {
                                Text(String(localized: "today.phases.current"))
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(phase.accentColor)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 7)
                                    .background(phase.secondaryColor, in: Capsule())
                            }
                        }
                        Text(phase.localizedName)
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                            .accessibilityAddTraits(.isHeader)
                        Text(rangeLabel)
                            .font(.headline.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(phase.heroSummary)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        PhaseDetailRow(title: String(localized: "today.energy"), value: phase.energyLabel)
                        PhaseDetailRow(title: String(localized: "today.strength"), value: phase.strengthLabel)
                    }
                    .padding(20)
                    .background(phase.secondaryColor.opacity(0.95), in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    detailCard(title: String(localized: "today.phaseDetail.bodyImpact"),    body: phase.bodyImpact)
                    detailCard(title: String(localized: "today.phaseDetail.trainingFocus"), body: phase.trainingFocus)
                    detailCard(title: String(localized: "today.gymTip"),                    body: phase.gymTip)
                }
                .padding(20)
            }
            .navigationTitle(String(localized: "today.phaseDetail.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "sheet.log.cancel")) { dismiss() }
                }
            }
        }
    }

    private func detailCard(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            Text(body).foregroundStyle(.secondary)
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

private struct PhaseDetailRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).fontWeight(.semibold)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}
