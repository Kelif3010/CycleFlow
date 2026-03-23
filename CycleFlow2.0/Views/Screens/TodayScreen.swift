import SwiftUI
import SwiftData

struct TodayScreen: View {
    @Environment(\.modelContext) private var modelContext

    let settings: CycleSettings
    let records: [CycleRecord]
    let entries: [CycleEntry]
    let healthKitManager: HealthKitManager
    let onLogPeriod: () -> Void
    let onShowSettings: () -> Void

    @Query(sort: \WorkoutEntry.date, order: .reverse) private var workouts: [WorkoutEntry]
    @Query(sort: \BodyMetric.date, order: .reverse) private var metrics: [BodyMetric]

    @State private var viewModel = TodayViewModel()
    @State private var selectedPhase: CyclePhase?
    @State private var showingWorkoutLog = false
    @State private var showingWeightLog = false
    @State private var showingCheckin = false
    @State private var checkinDismissedThisSession = false
    @State private var feedbackDismissedThisSession = false
    @State private var isQuickLoggingPeriod = false
    @State private var quickLogErrorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppDesign.Spacing.sectionSpacing) {
                    TodayHeroView(
                        phase: viewModel.currentPhase,
                        cycleDay: viewModel.cycleDay,
                        cycleLength: viewModel.cycleLength,
                        isInPowerWindow: viewModel.isInPowerWindow,
                        summary: viewModel.heroSummaryText,
                        gymTip: viewModel.heroGymTipText
                    )
                    .onTapGesture {
                        selectedPhase = viewModel.currentPhase
                    }
                    .premiumEntrance()
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        "\(viewModel.currentPhase.localizedName), \(String(localized: "today.hero.accessibility")) \(viewModel.cycleDay)"
                    )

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

                    actionButtons
                        .padding(.top, 2)
                        .premiumEntrance(delay: 0.15)

                    ForEach(Array(settings.visibleTodaySections.enumerated()), id: \.offset) { index, section in
                        todaySectionView(section)
                            .premiumEntrance(delay: 0.2 + Double(index) * 0.05)
                    }
                }
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.vertical, 16)
            }
            .background(Color(uiColor: .systemGroupedBackground))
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
                    "records": "\(records.count)",
                    "entries": "\(entries.count)",
                    "workouts": "\(workouts.count)",
                    "metrics": "\(metrics.count)",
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
                    metrics: metrics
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
                records: records
            )
        }
        .sheet(item: $selectedPhase) { phase in
            PhaseDetailSheet(
                phase: phase,
                rangeLabel: phaseRangeLabel(for: phase),
                isCurrentPhase: phase == viewModel.currentPhase
            )
        }
        .sheet(isPresented: $showingWorkoutLog) {
            WorkoutLogSheet(settings: settings, records: records, workouts: workouts)
        }
        .sheet(isPresented: $showingWeightLog) {
            BodyWeightLogSheet(settings: settings, records: records)
        }
        .sheet(isPresented: $showingCheckin) {
            MorningCheckinSheet(
                onSave: { _ in
                    viewModel.applyCheckin(workouts: workouts, metrics: metrics, records: records)
                },
                onSkip: {
                    checkinDismissedThisSession = true
                }
            )
        }
        .alert(
            String(localized: "sheet.save.failed.title", defaultValue: "Speichern fehlgeschlagen"),
            isPresented: Binding(
                get: { quickLogErrorMessage != nil },
                set: { isPresented in
                    if isPresented == false {
                        quickLogErrorMessage = nil
                    }
                }
            )
        ) {
            Button(String(localized: "common.ok", defaultValue: "OK"), role: .cancel) {
                quickLogErrorMessage = nil
            }
        } message: {
            Text(quickLogErrorMessage ?? "")
        }
        .onAppear {
            PredictionDebug.counter("TodayScreen.appear")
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

    private var todayFeedbackWorkout: WorkoutEntry? {
        let hour = Calendar.current.component(.hour, from: .now)
        guard hour >= 17, hour < 23 else { return nil }
        let today = Calendar.current.startOfDay(for: .now)
        return workouts.first(where: {
            Calendar.current.startOfDay(for: $0.date) == today && $0.decisionFeedback == nil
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
                            metrics: metrics
                        )
                    } label: {
                        Label(kind.localizedName, systemImage: kind.icon)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color(uiColor: .secondarySystemGroupedBackground), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
        .accessibilityElement(children: .contain)
    }

    private var actionButtons: some View {
        VStack(spacing: AppDesign.Spacing.elementSpacing) {
            Button(action: {
                showingWorkoutLog = true
            }) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        Image(systemName: "dumbbell.fill")
                        Text(String(localized: "today.logWorkoutButton"))
                            .fontWeight(.semibold)
                        Spacer()
                        if let dailyDecision = viewModel.dailyDecision {
                            Image(systemName: symbolName(for: dailyDecision.kind))
                                .font(.subheadline.weight(.bold))
                        }
                    }

                    if let dailyDecision = viewModel.dailyDecision {
                        Text(dailyDecision.kind.primaryActionHint)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Color.white.opacity(0.82))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .foregroundStyle(Color.white)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.vertical, 18)
                .background(workoutButtonTint, in: RoundedRectangle(cornerRadius: AppDesign.Radius.button, style: .continuous))
            }
            .buttonStyle(ScaleButtonStyle())
            .accessibilityLabel(String(localized: "today.logWorkoutButton"))
            .accessibilityValue(viewModel.dailyDecision?.kind.primaryActionHint ?? "")

            if shouldShowQuickPeriodActionCard {
                quickPeriodActionCard
            }

            HStack(spacing: AppDesign.Spacing.elementSpacing) {
                Button(action: {
                    onLogPeriod()
                }) {
                    HStack {
                        Image(systemName: shouldShowQuickPeriodActionCard ? "square.and.pencil" : "drop.fill")
                        Text(periodDetailsButtonTitle)
                            .fontWeight(.semibold)
                    }
                    .foregroundStyle(shouldShowQuickPeriodActionCard ? Color.primary : Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(periodDetailsButtonBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.button, style: .continuous))
                }
                .buttonStyle(ScaleButtonStyle())
                .accessibilityLabel(periodDetailsButtonTitle)

                Button(action: {
                    showingWeightLog = true
                }) {
                    HStack {
                        Image(systemName: "scalemass.fill")
                        Text(String(localized: "today.logWeightButton", defaultValue: "Gewicht"))
                            .fontWeight(.semibold)
                    }
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: AppDesign.Radius.button, style: .continuous))
                }
                .buttonStyle(ScaleButtonStyle())
                .accessibilityLabel(String(localized: "today.logWeightButton", defaultValue: "Gewicht loggen"))
            }

            if let weightSummary = viewModel.weightSummary {
                BodyWeightContextCard(summary: weightSummary)
            }
        }
    }

    private var quickPeriodActionCard: some View {
        Button {
            if hasPeriodLoggedToday {
                onLogPeriod()
                return
            }

            Task {
                await quickLogPeriodForToday()
            }
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(quickPeriodCardTitle)
                        .font(.headline.weight(.semibold))

                    Text(quickPeriodCardSubtitle)
                        .font(.subheadline)
                        .foregroundStyle(hasPeriodLoggedToday ? Color.secondary : Color.white.opacity(0.82))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                if isQuickLoggingPeriod {
                    ProgressView()
                        .tint(hasPeriodLoggedToday ? Color.red : Color.white)
                } else {
                    Image(systemName: hasPeriodLoggedToday ? "checkmark.circle.fill" : "drop.circle.fill")
                        .font(.title2.weight(.bold))
                }
            }
            .foregroundStyle(hasPeriodLoggedToday ? Color.red : Color.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
            .background(
                hasPeriodLoggedToday
                    ? AnyShapeStyle(Color.red.opacity(0.08))
                    : AnyShapeStyle(Color.red.gradient),
                in: RoundedRectangle(cornerRadius: AppDesign.Radius.button, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppDesign.Radius.button, style: .continuous)
                    .strokeBorder(hasPeriodLoggedToday ? Color.red.opacity(0.25) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(ScaleButtonStyle())
        .disabled(isQuickLoggingPeriod)
        .accessibilityLabel(quickPeriodCardTitle)
        .accessibilityValue(quickPeriodCardSubtitle)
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
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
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
                    HStack(spacing: 10) {
                        Button {
                            onLogPeriod()
                        } label: {
                            Label(
                                String(localized: "today.zeroState.ctaPeriod", defaultValue: "Periode loggen"),
                                systemImage: "drop.fill"
                            )
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(.red, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        Button {
                            showingWorkoutLog = true
                        } label: {
                            Label(
                                String(localized: "today.zeroState.ctaWorkout", defaultValue: "Training"),
                                systemImage: "dumbbell.fill"
                            )
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(.ultraThinMaterial, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(AppDesign.Spacing.cardPadding)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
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
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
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
            hasher.combine(workout.workoutType)
            hasher.combine(workout.durationSeconds)
            hasher.combine(workout.cycleDay)
            hasher.combine(workout.phaseRaw)
            hasher.combine(workout.rpe)
            hasher.combine(workout.isPR)
            hasher.combine(workout.feelRaw)
            hasher.combine(workout.healthKitUUID)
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

    private var workoutButtonTint: Color {
        guard let dailyDecision = viewModel.dailyDecision else {
            return .accentColor
        }

        switch dailyDecision.kind {
        case .push:
            return viewModel.currentPhase == .ovulation ? CyclePhase.ovulation.accentColor : viewModel.currentPhase.accentColor
        case .moderate:
            return viewModel.currentPhase.accentColor
        case .recovery:
            return viewModel.currentPhase == .menstruation ? CyclePhase.menstruation.accentColor : CyclePhase.luteal.accentColor
        }
    }

    private func symbolName(for kind: TodayViewModel.DailyDecision.Kind) -> String {
        switch kind {
        case .push:
            return "bolt.fill"
        case .moderate:
            return "equal.circle.fill"
        case .recovery:
            return "figure.mind.and.body"
        }
    }

    private var todayEntry: CycleEntry? {
        let today = Calendar.current.startOfDay(for: .now)
        return PeriodTrackingReconciler.entriesByDay(entries)[today]
    }

    private var hasPeriodLoggedToday: Bool {
        todayEntry?.flow != nil
    }

    private var shouldShowQuickPeriodActionCard: Bool {
        hasPeriodLoggedToday || viewModel.currentPhase == .menstruation || viewModel.daysUntilPeriod <= 1
    }

    private var quickPeriodCardTitle: String {
        if hasPeriodLoggedToday {
            return String(localized: "today.quickPeriod.loggedTitle", defaultValue: "Periode eingetragen")
        }

        return String(localized: "today.quickPeriod.title", defaultValue: "Periode heute")
    }

    private var quickPeriodCardSubtitle: String {
        if hasPeriodLoggedToday {
            return String(
                localized: "today.quickPeriod.loggedSubtitle",
                defaultValue: "Heute bereits gespeichert. Tippe, um Details hinzuzufügen."
            )
        }

        return String(
            localized: "today.quickPeriod.subtitle",
            defaultValue: "Wenn deine Blutung heute begonnen hat, speichern wir sie mit einem Tap als mittel."
        )
    }

    private var periodDetailsButtonTitle: String {
        if shouldShowQuickPeriodActionCard {
            return String(
                localized: "today.logPeriodDetailsButton",
                defaultValue: "Details hinzufügen"
            )
        }

        return String(localized: "today.logPeriodButton")
    }

    private var periodDetailsButtonBackground: some ShapeStyle {
        if shouldShowQuickPeriodActionCard {
            return AnyShapeStyle(.thinMaterial)
        }

        return AnyShapeStyle(viewModel.currentPhase.accentColor)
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

    @MainActor
    private func quickLogPeriodForToday() async {
        guard isQuickLoggingPeriod == false else {
            return
        }

        isQuickLoggingPeriod = true
        quickLogErrorMessage = nil
        defer { isQuickLoggingPeriod = false }

        var draft = viewModel.makeDraft(from: entries)
        draft.date = .now
        draft.flow = .medium

        do {
            try await viewModel.save(
                draft: draft,
                modelContext: modelContext,
                settings: settings,
                records: records,
                healthKitManager: healthKitManager
            )
            AppDesign.Haptics.commit()
        } catch {
            quickLogErrorMessage = SheetActionPerformer.errorMessage(for: error)
            AppDesign.Haptics.error()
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
