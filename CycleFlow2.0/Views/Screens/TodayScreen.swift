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

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppDesign.Spacing.sectionSpacing) {
                    if healthKitManager.dailyHealthSyncStatus.isVisible {
                        DailyHealthSyncStatusCard(status: healthKitManager.dailyHealthSyncStatus)
                            .premiumEntrance(delay: 0.02)
                    }

                    TodayHeroView(
                        phase: viewModel.currentPhase,
                        cycleDay: viewModel.cycleDay,
                        cycleLength: viewModel.cycleLength,
                        periodDuration: viewModel.periodDuration,
                        isInPowerWindow: viewModel.isInPowerWindow,
                    )
                    .onTapGesture {
                        selectedPhase = viewModel.currentPhase
                    }
                    .premiumEntrance()
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        "\(viewModel.currentPhase.localizedName), \(String(localized: "today.hero.accessibility")) \(viewModel.cycleDay)"
                    )
                    .accessibilityAddTraits(.isButton)
                    .accessibilityAction { selectedPhase = viewModel.currentPhase }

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

                    if viewModel.shouldShowCheckin && !checkinDismissedThisSession {
                        checkinCard
                            .premiumEntrance(delay: 0.08)
                    }

                    if let dailyDecision = viewModel.dailyDecision {
                        TodayDecisionCard(
                            decision: dailyDecision,
                            phase: viewModel.currentPhase
                        )
                        .premiumEntrance(delay: 0.1)
                    }

                    if let workout = todayFeedbackWorkout, !feedbackDismissedThisSession {
                        feedbackCard(for: workout)
                            .premiumEntrance(delay: 0.11)
                    }

                    if let weightSummary = viewModel.weightSummary {
                        BodyWeightContextCard(summary: weightSummary)
                            .padding(.top, 2)
                            .premiumEntrance(delay: 0.15)
                    }

                    if !workouts.isEmpty {
                        recentWorkoutsCard
                            .premiumEntrance(delay: 0.18)
                    }

                    ForEach(Array(settings.visibleTodaySections.enumerated()), id: \.offset) { index, section in
                        todaySectionView(section)
                            .premiumEntrance(delay: 0.2 + Double(index) * 0.05)
                    }
                }
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.vertical, 16)
            }
            .background(AppDesign.Palette.screenBackground)
            .refreshable {
                await synchronizeHealthData()
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                HStack {
                    Spacer()
                    Button {
                        onShowSettings()
                    } label: {
                        Image(systemName: "person.circle.fill")
                            .font(.system(size: 26, weight: .medium))
                            .foregroundStyle(viewModel.currentPhase.accentColor)
                            .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .padding(.trailing, AppDesign.Spacing.screenPadding)
                    .accessibilityLabel(String(localized: "today.settingsButton", defaultValue: "Einstellungen"))
                }
                .padding(.top, 10)
                .padding(.bottom, 6)
                .background(.clear)
            }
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
            // Step 1: immediate synchronous update (no HK latency)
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
            // Step 2: enrich with async recovery snapshot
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
                onSkip: {
                    checkinDismissedThisSession = true
                },
                sleepContext: todayHealthContext
            )
        }
        .onAppear {
            PredictionDebug.counter("TodayScreen.appear")
            PredictionDebug.event(
                "today.screen.appear",
                metadata: [
                    "refreshKey": "\(refreshKey)",
                ],
                logger: PredictionLog.lifecycle,
                level: .info
            )
            AnalyticsService.shared.trackTodayOpened()
            applyPendingFeedbackIfNeeded()
        }
        .predictionDebugRenderProbe("TodayScreen")
    }

    private var checkinCard: some View {
        Button {
            showingCheckin = true
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "checkin.card.title", defaultValue: "Wie geht es dir heute?"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(String(localized: "checkin.card.subtitle", defaultValue: "Kurz einchecken — beeinflusst deinen Trainings-Tipp"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Image(systemName: "sun.horizon.fill")
                    .font(.title2)
                    .foregroundStyle(viewModel.currentPhase.accentColor)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
            .overlay(alignment: .topTrailing) {
                Button {
                    checkinDismissedThisSession = true
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                        .padding(8)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "checkin.skip", defaultValue: "Überspringen"))
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(String(localized: "checkin.card.title", defaultValue: "Wie geht es dir heute?"))
        .accessibilityHint(String(localized: "checkin.card.subtitle", defaultValue: "Kurz einchecken — beeinflusst deinen Trainings-Tipp"))
    }

    private var recentWorkoutsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(String(localized: "today.recentWorkouts.title", defaultValue: "Letzte Aktivität"))
                    .font(.title3.weight(.semibold))
                Spacer()
                Button {
                    showingWorkoutHistory = true
                } label: {
                    Text(String(localized: "today.recentWorkouts.showAll", defaultValue: "Alle ansehen"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(viewModel.currentPhase.accentColor)
                }
                .buttonStyle(.plain)
            }

            if let last = workouts.first {
                Button {
                    showingWorkoutHistory = true
                } label: {
                    RecentWorkoutRow(workout: last)
                }
                .buttonStyle(.plain)
            }
        }
        .accessibilityElement(children: .contain)
    }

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
                Button {
                    feedbackDismissedThisSession = true
                } label: {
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

    @ViewBuilder
    private func todaySectionView(_ section: TodaySection) -> some View {
        switch section {
        case .timeline:
            CycleTimelineView(
                cycleDay: viewModel.cycleDay,
                cycleLength: viewModel.cycleLength,
                periodDuration: viewModel.periodDuration
            )
        case .phases:
            phaseOverviewSection
        case .metrics:
            metricsSection
        case .quickStats:
            quickStats
        case .recentEntries:
            recentEntriesSection
        case .nutrition:
            NutritionTipCard(
                phase: viewModel.currentPhase,
                recommendation: viewModel.nutritionRecommendation
            )
        }
    }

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

    private var phaseOverviewSection: some View {
        VStack(alignment: .leading, spacing: AppDesign.Spacing.elementSpacing) {
            Text(String(localized: "today.phases.title"))
                .font(.title3.weight(.semibold))

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: AppDesign.Spacing.elementSpacing) {
                ForEach(CyclePhase.allCases) { phase in
                    Button {
                        selectedPhase = phase
                    } label: {
                        PhaseOverviewCard(
                            phase: phase,
                            rangeLabel: phaseRangeLabel(for: phase),
                            isCurrentPhase: phase == viewModel.currentPhase
                        )
                    }
                    .buttonStyle(ScaleButtonStyle())
                }
            }
        }
    }

    private func phaseRangeLabel(for phase: CyclePhase) -> String {
        let days = phaseDays()
        guard let phaseDays = days[phase], let first = phaseDays.first, let last = phaseDays.last else {
            return "T-"
        }

        if first == last {
            return "T\(first)"
        }

        return "T\(first)-\(last)"
    }

    private func phaseDays() -> [CyclePhase: [Int]] {
        var grouped: [CyclePhase: [Int]] = [:]

        for day in 1...viewModel.cycleLength {
            let phase = CycleCalculator().phase(
                cycleDay: day,
                periodDuration: viewModel.periodDuration,
                cycleLength: viewModel.cycleLength
            )
            grouped[phase, default: []].append(day)
        }

        return grouped
    }

    private var recentEntriesSection: some View {
        VStack(alignment: .leading, spacing: AppDesign.Spacing.elementSpacing) {
            Text(String(localized: "today.recentEntries"))
                .font(.title3.weight(.semibold))

            if viewModel.recentEntries.isEmpty {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(String(localized: "today.zeroState.title", defaultValue: "Noch kein Eintrag"))
                            .font(.headline.weight(.semibold))
                        Text(String(localized: "today.zeroState.body", defaultValue: "Starte jetzt – ein erster Eintrag hilft der App, dich besser zu verstehen."))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Label(
                        String(localized: "today.zeroState.plusHint", defaultValue: "Neue Einträge findest du unten über das Plus."),
                        systemImage: "plus.circle.fill"
                    )
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(viewModel.currentPhase.accentColor)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(AppDesign.Spacing.cardPadding)
                .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.04), lineWidth: 1)
                }
            } else {
                ForEach(viewModel.recentEntries) { entry in
                    HStack(alignment: .top, spacing: 14) {
                        Circle()
                            .fill((entry.flow ?? .medium) == .heavy || (entry.flow ?? .medium) == .veryHeavy ? CyclePhase.menstruation.accentColor : viewModel.currentPhase.secondaryColor)
                            .frame(width: 12, height: 12)
                            .padding(.top, 6)
                            .accessibilityHidden(true)

                        VStack(alignment: .leading, spacing: 6) {
                            Text(entry.date, format: .dateTime.day().month(.wide))
                                .font(.headline)
                            Text(entry.flow?.localizedName ?? String(localized: "today.entry.defaultFlow"))
                                .font(.subheadline.weight(.medium))
                            if let notes = entry.notes, notes.isEmpty == false {
                                Text(notes)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Spacer()

                        if let mood = entry.mood {
                            Text(mood.localizedName)
                                .font(.footnote.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(.ultraThinMaterial, in: Capsule())
                        }
                    }
                    .padding(AppDesign.Spacing.cardPadding)
                    .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.03), lineWidth: 1)
                    }
                }
            }
        }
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
        for record in records {
            hasher.combine(record.predictionStateSignature)
        }
    }

    private func combineEntries(into hasher: inout Hasher) {
        hasher.combine(entries.count)
        for entry in entries {
            hasher.combine(entry.predictionStateSignature)
        }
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

    @MainActor
    private func synchronizeHealthData() async {
        await healthKitManager.requestAuthorizationIfNeeded()

        _ = await healthKitManager.importWorkouts(
            modelContext: modelContext,
            settings: settings,
            records: records,
            existingWorkouts: workouts
        )

        let syncResult = await healthKitManager.synchronizeDailyHealthContextsWithVisibleProgress(
            modelContext: modelContext,
            settings: settings,
            records: records
        )
        let resolvedContexts = syncResult.contexts.isEmpty ? dailyHealthContexts : syncResult.contexts
        let resolvedWorkouts = currentWorkouts()

        viewModel.update(
            settings: settings,
            records: records,
            entries: entries,
            workouts: resolvedWorkouts,
            metrics: metrics,
            dailyHealthContexts: resolvedContexts
        )
        viewModel.applyRecoverySnapshot(
            syncResult.snapshot,
            workouts: resolvedWorkouts,
            metrics: metrics,
            records: records,
            dailyHealthContexts: resolvedContexts
        )
    }

    private func currentWorkouts() -> [WorkoutEntry] {
        (try? modelContext.fetch(
            FetchDescriptor<WorkoutEntry>(
                sortBy: [SortDescriptor(\.date, order: .reverse)]
            )
        )) ?? workouts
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

private struct DailyHealthSyncStatusCard: View {
    let status: HealthKitManager.DailyHealthSyncStatus

    private var tintColor: Color {
        switch status.state {
        case .synchronized:
            return .green
        case .failed:
            return .red
        case .hidden, .synchronizing:
            return .blue
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                Circle()
                    .fill(tintColor.opacity(status.isSuccessful ? 0.18 : 0.12))
                    .frame(width: 42, height: 42)

                if status.state == .synchronizing {
                    ProgressView(value: status.progressValue)
                        .progressViewStyle(.circular)
                        .tint(tintColor)
                        .frame(width: 26, height: 26)
                } else {
                    Image(systemName: iconName)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(tintColor)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(status.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                if let detail = status.detail, detail.isEmpty == false {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer()

            if status.state == .synchronizing {
                Text("\(status.progressPercent) %")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(tintColor)
            } else if status.isSuccessful {
                Text("100 %")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.green)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                .fill(status.isSuccessful ? Color.green.opacity(0.12) : AppDesign.Palette.cardBackground)
        )
        .overlay {
            RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                .strokeBorder(tintColor.opacity(status.isSuccessful ? 0.35 : 0.2), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
    }

    private var iconName: String {
        switch status.state {
        case .synchronized:
            return "checkmark.circle.fill"
        case .failed:
            return "exclamationmark.circle.fill"
        case .hidden, .synchronizing:
            return "arrow.triangle.2.circlepath.circle.fill"
        }
    }
}

private struct PhaseOverviewCard: View {
    let phase: CyclePhase
    let rangeLabel: String
    let isCurrentPhase: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(phase.localizedName)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(rangeLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if isCurrentPhase {
                    Text(String(localized: "today.phases.current"))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(phase.accentColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .background(phase.secondaryColor, in: Capsule())
                }
            }

            MiniMetricRow(
                title: String(localized: "today.energy"),
                value: phase.energyScore,
                qualitativeLabel: phase.energyLabel,
                tint: phase.accentColor
            )

            MiniMetricRow(
                title: String(localized: "today.strength"),
                value: phase.strengthScore,
                qualitativeLabel: phase.strengthLabel,
                tint: phase.accentColor.opacity(0.72)
            )
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(isCurrentPhase ? phase.accentColor.opacity(0.45) : .white.opacity(0.18), lineWidth: isCurrentPhase ? 1.5 : 1)
        }
    }
}

private struct MiniMetricRow: View {
    let title: String
    let value: Int
    let qualitativeLabel: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(qualitativeLabel)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(tint)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.primary.opacity(0.08))
                    Capsule()
                        .fill(tint)
                        .frame(width: proxy.size.width * CGFloat(value) / 100)
                }
            }
            .frame(height: 8)
        }
    }
}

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

                    detailCard(
                        title: String(localized: "today.phaseDetail.bodyImpact"),
                        body: phase.bodyImpact
                    )

                    detailCard(
                        title: String(localized: "today.phaseDetail.trainingFocus"),
                        body: phase.trainingFocus
                    )

                    detailCard(
                        title: String(localized: "today.gymTip"),
                        body: phase.gymTip
                    )
                }
                .padding(20)
            }
            .navigationTitle(String(localized: "today.phaseDetail.title"))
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

    @ViewBuilder
    private func detailCard(title: String, body: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            Text(body)
                .foregroundStyle(.secondary)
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

private struct RecentWorkoutRow: View {
    let workout: WorkoutEntry

    private var durationMinutes: Int {
        Int(workout.durationSeconds / 60)
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(workout.phase.accentColor.opacity(0.14))
                    .frame(width: 44, height: 44)
                Image(systemName: workout.sfSymbol)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(workout.phase.accentColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(workout.displayName)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    if workout.isPR {
                        Text("PR")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(workout.phase.accentColor, in: Capsule())
                    }
                }
                HStack(spacing: 6) {
                    Text(workout.date, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if durationMinutes > 0 {
                        Text("· \(durationMinutes) Min")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer(minLength: 0)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(14)
        .background(AppDesign.Palette.cardBackground,
                    in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.04), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(workout.displayName), \(durationMinutes) Minuten")
        .accessibilityHint(String(localized: "today.recentWorkouts.hint", defaultValue: "Alle Aktivitäten anzeigen"))
    }
}
