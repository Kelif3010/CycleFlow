import SwiftUI
import SwiftData
import Charts

struct InsightsScreen: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(PurchaseManager.self) private var purchaseManager
    let settings: CycleSettings
    let records: [CycleRecord]

    @Query(sort: \WorkoutEntry.date, order: .reverse) private var workouts: [WorkoutEntry]
    @Query(sort: \BodyMetric.date, order: .reverse) private var metrics: [BodyMetric]
    @Query(sort: \CycleEntry.date, order: .reverse) private var entries: [CycleEntry]
    @Query(sort: \DailyHealthContext.date, order: .reverse) private var dailyHealthContexts: [DailyHealthContext]
    @State private var viewModel = InsightsViewModel()
    @State private var selectedSegment: InsightSegment = .overview
    @State private var isShowingPaywall = false
    @State private var selectedPhaseDetail: CyclePhase?
    @State private var showingZyklusTrend = false
    @State private var showingGewichtTrend = false
    @State private var showingHeatmap = false
    @State private var selectedMuster: InsightsViewModel.SymptomPattern?
    @State private var showingStimmungsverlauf = false
    @State private var showingPRAnalyse = false
    @State private var showingRegenMuster = false
    @State private var showingHRVTrend = false
    @State private var showingPerformanceProfil = false

    private enum InsightSegment: String, CaseIterable {
        case overview, patterns, progress

        var title: String {
            switch self {
            case .overview: return String(localized: "insights.segment.overview", defaultValue: "Uebersicht")
            case .patterns: return String(localized: "insights.segment.patterns", defaultValue: "Muster")
            case .progress: return String(localized: "insights.segment.progress", defaultValue: "Entwicklung")
            }
        }
    }

    init(settings: CycleSettings, records: [CycleRecord]) {
        self.settings = settings
        self.records = records
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppDesign.Spacing.sectionSpacing) {
                    switch selectedSegment {
                    case .overview:
                        overviewContent
                    case .patterns:
                        patternsContent
                    case .progress:
                        progressContent
                    }
                }
                .padding(.top, 16)
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.bottom, 40)
                .animation(.easeInOut(duration: 0.2), value: selectedSegment)
            }
            .background(AppDesign.Palette.screenBackground)
            .safeAreaInset(edge: .top) {
                Picker(String(localized: "insights.picker.label", defaultValue: "Bereich"), selection: $selectedSegment) {
                    ForEach(InsightSegment.allCases, id: \.self) { segment in
                        Text(segment.title).tag(segment)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.top, 8)
                .padding(.bottom, 6)
                .background(AppDesign.Palette.screenBackground)
            }
            .navigationTitle(String(localized: "tab.insights"))
            .task(id: refreshKey) {
                PredictionDebug.event(
                    "insights.task.triggered",
                    metadata: [
                        "refreshKey": "\(refreshKey)",
                        "records": "\(records.count)",
                        "workouts": "\(workouts.count)",
                        "metrics": "\(metrics.count)",
                        "dailyHealthContexts": "\(dailyHealthContexts.count)",
                    ],
                    logger: PredictionLog.lifecycle
                )
                PredictionDebug.measure("InsightsScreen.task") {
                    viewModel.update(
                        settings: settings,
                        records: records,
                        entries: entries,
                        workouts: workouts,
                        metrics: metrics,
                        dailyHealthContexts: dailyHealthContexts
                    )
                }
                PredictionDebug.event(
                    "insights.task.completed",
                    metadata: [
                        "refreshKey": "\(refreshKey)",
                    ],
                    logger: PredictionLog.lifecycle,
                    level: .info
                )
            }
        }
        .onAppear {
            PredictionDebug.counter("InsightsScreen.appear")
            PredictionDebug.event(
                "insights.screen.appear",
                metadata: [
                    "refreshKey": "\(refreshKey)",
                    "segment": selectedSegment.rawValue,
                ],
                logger: PredictionLog.lifecycle,
                level: .info
            )
            AnalyticsService.shared.trackInsightsOpened()
        }
        .predictionDebugRenderProbe("InsightsScreen")
        .sheet(isPresented: $isShowingPaywall) {
            PaywallSheet()
        }
        .sheet(item: $selectedPhaseDetail) { phase in
            PhaseInsightDetailSheet(phase: phase, settings: settings, records: records, healthContexts: dailyHealthContexts)
        }
        .sheet(isPresented: $showingZyklusTrend) {
            ZykluslängenTrendSheet(records: records, settings: settings)
        }
        .sheet(isPresented: $showingGewichtTrend) {
            GewichtTrendSheet(metrics: metrics, records: records, settings: settings)
        }
        .sheet(item: $selectedMuster) { pattern in
            MusterDetailSheet(
                pattern: pattern,
                cycleEntries: entries,
                cycleCount: viewModel.symptomDataCycleCount,
                settings: settings
            )
        }
        .sheet(isPresented: $showingStimmungsverlauf) {
            StimmungsverlaufSheet(settings: settings)
        }
        .sheet(isPresented: $showingHeatmap) {
            WorkoutHeatmapSheet(workouts: workouts)
        }
        .sheet(isPresented: $showingPRAnalyse) {
            PRAnalyseSheet(workouts: workouts)
        }
        .sheet(isPresented: $showingRegenMuster) {
            RegenMusterSheet()
        }
        .sheet(isPresented: $showingHRVTrend) {
            HRVTrendSheet()
        }
        .sheet(isPresented: $showingPerformanceProfil) {
            PerformanceProfilSheet()
        }
    }

    private let insightsWorkoutThreshold = 5

    /// Alle Trainings mit hinterlegtem Anstrengungswert zählen für Muster-Algorithmen.
    private var rpeWorkouts: [WorkoutEntry] { workouts.filter { $0.rpe != nil } }
    private var appleHealthWorkouts: [WorkoutEntry] { workouts.filter { $0.healthKitUUID != nil } }
    private var appleHealthWorkoutsWithEffort: [WorkoutEntry] { appleHealthWorkouts.filter { $0.rpe != nil } }
    private var appleHealthWorkoutsWithoutEffort: [WorkoutEntry] { appleHealthWorkouts.filter { $0.rpe == nil } }

    private var personalInsightsActivationCard: some View {
        let rpeCount = rpeWorkouts.count
        let appleHealthWithoutEffortCount = appleHealthWorkoutsWithoutEffort.count
        let appleHealthWithEffortCount = appleHealthWorkoutsWithEffort.count
        let progress = min(CGFloat(rpeCount) / CGFloat(insightsWorkoutThreshold), 1.0)
        let remaining = max(0, insightsWorkoutThreshold - rpeCount)

        return VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "insights.personal.title", defaultValue: "Persönliche Muster"))
                .font(.title3.weight(.semibold))

            HStack(alignment: .top, spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(Color.purple.opacity(0.15), lineWidth: 6)
                        .frame(width: 56, height: 56)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(Color.purple, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 56, height: 56)
                        .animation(.easeInOut, value: rpeCount)
                    Text("\(min(rpeCount, insightsWorkoutThreshold))/\(insightsWorkoutThreshold)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.purple)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(
                        remaining == 0
                            ? String(localized: "insights.personal.almostThere", defaultValue: "Fast da – noch etwas mehr Variation nötig.")
                            : String(format: String(localized: "insights.personal.remaining", defaultValue: "Noch %d Training%@ bis zu deinem ersten Muster."), remaining, remaining == 1 ? "" : "s")
                    )
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                    Text(String(localized: "insights.personal.hint", defaultValue: "Trainings mit Anstrengungswert und Körpergefühl geben der App genug Kontext für persönliche Phasen-Muster. Direkt in CycleFlow geloggte Einheiten sind dafür am vollständigsten."))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if appleHealthWithoutEffortCount > 0 || appleHealthWithEffortCount > 0 {
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "info.circle")
                                .font(.caption.weight(.semibold))
                                .padding(.top, 1)
                            Text(appleHealthImportHint(
                                workoutsWithEffort: appleHealthWithEffortCount,
                                workoutsWithoutEffort: appleHealthWithoutEffortCount
                            ))
                                .font(.caption)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .foregroundStyle(.orange)
                        .padding(10)
                        .background(.orange.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppDesign.Spacing.cardPadding)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                .strokeBorder(Color.purple.opacity(0.08), lineWidth: 1)
        }
    }

    private func appleHealthImportHint(
        workoutsWithEffort: Int,
        workoutsWithoutEffort: Int
    ) -> String {
        switch (workoutsWithEffort, workoutsWithoutEffort) {
        case let (withEffort, withoutEffort) where withEffort > 0 && withoutEffort > 0:
            return "Apple Health hat \(withEffort) Trainings mit Anstrengungswert erkannt. Diese helfen bereits bei persönlichen Mustern. \(withoutEffort) weitere Trainings ohne Anstrengungswert zählen noch nicht."
        case let (withEffort, _) where withEffort > 0:
            return "Apple Health hat \(withEffort) Trainings mit Anstrengungswert erkannt. Diese helfen bereits bei deinen persönlichen Mustern."
        case let (_, withoutEffort) where withoutEffort > 0:
            return "Apple Health hat \(withoutEffort) Trainings ohne Anstrengungswert erkannt. Diese zählen noch nicht für Muster."
        default:
            return ""
        }
    }

    private var refreshKey: Int {
        var hasher = Hasher()
        hasher.combine(settings.dataIntegritySignature)
        hasher.combine(records.count)
        for record in records {
            hasher.combine(record.predictionStateSignature)
        }
        hasher.combine(workouts.count)
        for workout in workouts {
            hasher.combine(workout.id)
            hasher.combine(workout.date.timeIntervalSinceReferenceDate)
            hasher.combine(workout.cycleDay)
            hasher.combine(workout.phaseRaw)
            hasher.combine(workout.rpe)
            hasher.combine(workout.workoutType)
        }
        hasher.combine(metrics.count)
        for metric in metrics {
            hasher.combine(metric.id)
            hasher.combine(metric.date.timeIntervalSinceReferenceDate)
            hasher.combine(metric.weight)
            hasher.combine(metric.isBloated)
            hasher.combine(metric.healthKitUUID)
            hasher.combine(metric.sourceRaw)
        }
        hasher.combine(dailyHealthContexts.count)
        for context in dailyHealthContexts.prefix(21) {
            hasher.combine(context.id)
            hasher.combine(context.date.timeIntervalSinceReferenceDate)
            hasher.combine(context.sleepDurationHours)
            hasher.combine(context.sleepConsistencyScore)
            hasher.combine(context.restingHeartRate)
            hasher.combine(context.heartRateVariability)
            hasher.combine(context.temperatureMeasurementCelsius)
            hasher.combine(context.stepCount)
            hasher.combine(context.activeEnergyKilocalories)
            hasher.combine(context.updatedAt.timeIntervalSinceReferenceDate)
        }
        return hasher.finalize()
    }

    @ViewBuilder private var overviewContent: some View {
        if let insight = viewModel.currentPhaseInsight {
            CoachHeroCard(insight: insight)
        }
        if let accuracy = viewModel.predictionAccuracy {
            PredictionAccuracyCard(accuracy: accuracy)
        }
        if !viewModel.energyForecast.isEmpty {
            EnergyForecastChart(points: viewModel.energyForecast)
        }
        if let summary = viewModel.weightContextSummary {
            WeightContextSection(summary: summary)
        }
        phaseTilesSection
        prAnalyseEntryCard
        regenMusterEntryCard
        hrvTrendEntryCard
        performanceProfilEntryCard
    }

    private var phaseTilesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "insights.phases.title", defaultValue: "Phasen-Details"))
                .font(.headline.weight(.semibold))

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(CyclePhase.allCases) { phase in
                    Button {
                        selectedPhaseDetail = phase
                    } label: {
                        phaseTile(phase: phase)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func phaseTile(phase: CyclePhase) -> some View {
        let phaseWorkoutCount = workouts.filter { $0.phase == phase }.count

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                ZStack {
                    Circle()
                        .fill(phase.accentColor.opacity(0.14))
                        .frame(width: 36, height: 36)
                    Image(systemName: phaseIconName(phase))
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(phase.accentColor)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary.opacity(0.5))
            }

            Text(phase.localizedName)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)

            if phaseWorkoutCount > 0 {
                Text(String(format: String(localized: "insights.phases.workoutCount", defaultValue: "%d Training%@"), phaseWorkoutCount, phaseWorkoutCount == 1 ? "" : "s"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text(String(localized: "insights.phases.noData", defaultValue: "Noch keine Daten"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(phase.accentColor.opacity(0.12), lineWidth: 1)
        }
    }

    private func phaseIconName(_ phase: CyclePhase) -> String {
        switch phase {
        case .menstruation: return "drop.fill"
        case .follicular:   return "leaf.fill"
        case .ovulation:    return "sparkles"
        case .luteal:       return "moon.fill"
        }
    }

    // MARK: - PR-Trend Entry Card

    private var prAnalyseEntryCard: some View {
        let prWorkouts = workouts.filter { $0.isPR }
        let totalPRs = prWorkouts.count

        let bestPhase: CyclePhase? = {
            let grouped = Dictionary(grouping: prWorkouts, by: { $0.phase })
            return grouped.max(by: { $0.value.count < $1.value.count })?.key
        }()

        let prPerCycle: Double = {
            let cycleCount = max(1, records.filter { !$0.isSeed }.count)
            return Double(totalPRs) / Double(cycleCount)
        }()
        let prRateLabel = prPerCycle >= 3 ? "Hoch" : prPerCycle >= 1 ? "Mittel" : "Gering"
        let maxRPE = prWorkouts.compactMap { $0.rpe }.max()

        return Button {
            showingPRAnalyse = true
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(CyclePhase.ovulation.accentColor.opacity(0.18))
                            .frame(width: 44, height: 44)
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(CyclePhase.ovulation.accentColor)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("PR-Trend Analyse")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        Text(
                            totalPRs > 0
                                ? "Deine persönlichen Rekorde (PRs) am häufigsten während der \(bestPhase?.localizedName ?? "Ovulationsphase")."
                                : "Markiere Workouts als PR um deinen Trend zu sehen."
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineSpacing(2)
                    }
                }
                .padding(16)

                if totalPRs > 0 {
                    // Stats row
                    HStack(spacing: 0) {
                        prStatColumn(
                            label: "MAX RPE",
                            value: maxRPE.map { "\($0)" } ?? "–"
                        )
                        Divider().frame(height: 30)
                        prStatColumn(
                            label: "BESTE PHASE",
                            value: bestPhase.map { $0.localizedName } ?? "–"
                        )
                        Divider().frame(height: 30)
                        prStatColumn(
                            label: "PR RATE",
                            value: prRateLabel,
                            valueColor: prPerCycle >= 3 ? CyclePhase.ovulation.accentColor : .primary
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }

                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Text(String(localized: "insights.more_stats", defaultValue: "Mehr Statistiken"))
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                            .tracking(0.6)
                            .textCase(.uppercase)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(CyclePhase.ovulation.accentColor)
                    .frame(width: 4)
                    .padding(.vertical, 12)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(CyclePhase.ovulation.accentColor.opacity(0.15), lineWidth: 1)
            }
            .shadow(color: CyclePhase.ovulation.accentColor.opacity(0.08), radius: 16, x: 0, y: 6)
        }
        .buttonStyle(.plain)
    }

    private func prStatColumn(label: String, value: String, valueColor: Color = .primary) -> some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
                .tracking(0.6)
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(valueColor)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Regenerations-Muster Entry Card

    private var regenMusterEntryCard: some View {
        // Preview stats
        let contexts = dailyHealthContexts.filter { $0.phase != nil }
        let totalDays = contexts.count

        let bestSleepPhase: CyclePhase? = CyclePhase.allCases.compactMap { phase -> (CyclePhase, Double)? in
            let vals = contexts.filter { $0.phase == phase }.compactMap(\.sleepDurationHours)
            guard vals.count >= 3 else { return nil }
            return (phase, vals.reduce(0,+) / Double(vals.count))
        }.max(by: { $0.1 < $1.1 })?.0

        let latestHRV: Double? = dailyHealthContexts.compactMap(\.heartRateVariability).first

        let avgRHR: Double? = {
            let vals = dailyHealthContexts.compactMap(\.restingHeartRate)
            guard vals.count >= 3 else { return nil }
            return vals.reduce(0,+) / Double(vals.count)
        }()

        return Button { showingRegenMuster = true } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(Color.purple.opacity(0.15))
                            .frame(width: 44, height: 44)
                        Image(systemName: "bed.double.fill")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(Color.purple.opacity(0.85))
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Regenerations-Muster")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        Text(
                            totalDays >= 5
                                ? "Schlaf & HRV pro Phase — basiert auf \(totalDays) Tagen"
                                : "Verbinde Apple Health für Schlaf- & HRV-Auswertung."
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineSpacing(2)
                    }
                }
                .padding(16)

                if totalDays >= 5 {
                    HStack(spacing: 0) {
                        insightStatColumn(
                            label: "BEST SCHLAF",
                            value: bestSleepPhase?.localizedName ?? "–"
                        )
                        Divider().frame(height: 30)
                        insightStatColumn(
                            label: "HRV AKTUELL",
                            value: latestHRV.map { "\(Int($0.rounded())) ms" } ?? "–"
                        )
                        Divider().frame(height: 30)
                        insightStatColumn(
                            label: "RUHEPULS Ø",
                            value: avgRHR.map { "\(Int($0.rounded())) bpm" } ?? "–"
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }

                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Text("DETAILS")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .tracking(0.6)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.purple.opacity(0.8))
                    .frame(width: 4)
                    .padding(.vertical, 12)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.purple.opacity(0.12), lineWidth: 1)
            }
            .shadow(color: Color.purple.opacity(0.07), radius: 14, x: 0, y: 5)
        }
        .buttonStyle(.plain)
    }

    // MARK: - HRV Trend Entry Card

    private var hrvTrendEntryCard: some View {
        let hrvValues = dailyHealthContexts.compactMap(\.heartRateVariability)
        let latestHRV = hrvValues.first
        let baselineVals = hrvValues.sorted()
        let baseline: Double? = baselineVals.isEmpty ? nil : baselineVals[baselineVals.count / 2]
        let deviation: Double? = latestHRV.flatMap { hrv in baseline.map { hrv - $0 } }

        let currentPhaseForHRV: CyclePhase? = dailyHealthContexts.first(where: { $0.heartRateVariability != nil })?.phase

        return Button { showingHRVTrend = true } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(CyclePhase.follicular.accentColor.opacity(0.15))
                            .frame(width: 44, height: 44)
                        Image(systemName: "waveform.path.ecg")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(CyclePhase.follicular.accentColor)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("HRV & Zyklus")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        Text(
                            latestHRV != nil
                                ? "Herzratenvariabilität im Phasen-Verlauf"
                                : "Verbinde Apple Health für HRV-Daten."
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineSpacing(2)
                    }
                }
                .padding(16)

                if latestHRV != nil {
                    HStack(spacing: 0) {
                        insightStatColumn(
                            label: "AKTUELL",
                            value: latestHRV.map { "\(Int($0.rounded())) ms" } ?? "–",
                            valueColor: CyclePhase.follicular.accentColor
                        )
                        Divider().frame(height: 30)
                        insightStatColumn(
                            label: "VS BASELINE",
                            value: deviation.map { String(format: "%+.0f ms", $0) } ?? "–",
                            valueColor: deviation.map { $0 >= 0 ? Color(red: 0.18, green: 0.61, blue: 0.44) : .orange } ?? .primary
                        )
                        Divider().frame(height: 30)
                        insightStatColumn(
                            label: "PHASE",
                            value: currentPhaseForHRV?.localizedName ?? "–"
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }

                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Text("DETAILS")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .tracking(0.6)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(CyclePhase.follicular.accentColor)
                    .frame(width: 4)
                    .padding(.vertical, 12)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(CyclePhase.follicular.accentColor.opacity(0.15), lineWidth: 1)
            }
            .shadow(color: CyclePhase.follicular.accentColor.opacity(0.07), radius: 14, x: 0, y: 5)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Performance-Profil Entry Card

    private var performanceProfilEntryCard: some View {
        let kraftPhase: CyclePhase? = {
            CyclePhase.allCases.max(by: { a, b in
                let countA = workouts.filter { $0.phase == a && isKraftWorkout($0) }.count
                let countB = workouts.filter { $0.phase == b && isKraftWorkout($0) }.count
                return countA < countB
            })
        }()
        let ausdauerPhase: CyclePhase? = {
            CyclePhase.allCases.max(by: { a, b in
                let countA = workouts.filter { $0.phase == a && isAusdauerWorkout($0) }.count
                let countB = workouts.filter { $0.phase == b && isAusdauerWorkout($0) }.count
                return countA < countB
            })
        }()
        let topPRPhase: CyclePhase? = {
            let prWorkouts = workouts.filter { $0.isPR }
            guard !prWorkouts.isEmpty else { return nil }
            let grouped = Dictionary(grouping: prWorkouts, by: { $0.phase })
            return grouped.max(by: { $0.value.count < $1.value.count })?.key
        }()

        return Button { showingPerformanceProfil = true } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(CyclePhase.ovulation.accentColor.opacity(0.15))
                            .frame(width: 44, height: 44)
                        Image(systemName: "chart.bar.fill")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(CyclePhase.ovulation.accentColor)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Performance-Profil")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        Text(
                            workouts.isEmpty
                                ? "Logge Trainings um dein Profil zu sehen."
                                : "Kraft & Ausdauer nach Phase"
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .lineSpacing(2)
                    }
                }
                .padding(16)

                if !workouts.isEmpty {
                    HStack(spacing: 0) {
                        insightStatColumn(
                            label: "KRAFT PEAK",
                            value: kraftPhase?.localizedName ?? "–"
                        )
                        Divider().frame(height: 30)
                        insightStatColumn(
                            label: "AUSDAUER",
                            value: ausdauerPhase?.localizedName ?? "–"
                        )
                        Divider().frame(height: 30)
                        insightStatColumn(
                            label: "TOP PR-PHASE",
                            value: topPRPhase?.localizedName ?? "–",
                            valueColor: topPRPhase != nil ? CyclePhase.ovulation.accentColor : .primary
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }

                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Text("DETAILS")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .tracking(0.6)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(CyclePhase.ovulation.accentColor)
                    .frame(width: 4)
                    .padding(.vertical, 12)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(CyclePhase.ovulation.accentColor.opacity(0.15), lineWidth: 1)
            }
            .shadow(color: CyclePhase.ovulation.accentColor.opacity(0.07), radius: 14, x: 0, y: 5)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Shared stat column helper (for all entry cards)

    private func insightStatColumn(label: String, value: String, valueColor: Color = .primary) -> some View {
        VStack(spacing: 3) {
            Text(label)
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
                .tracking(0.6)
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
    }

    private func isKraftWorkout(_ w: WorkoutEntry) -> Bool {
        let t = w.workoutType.lowercased()
        return t.contains("kraft") || t.contains("weight") || t.contains("lift") ||
               t.contains("deadlift") || t.contains("bench") || t.contains("squat") ||
               t.contains("hiit") || t.contains("gym")
    }

    private func isAusdauerWorkout(_ w: WorkoutEntry) -> Bool {
        let t = w.workoutType.lowercased()
        return t.contains("lauf") || t.contains("run") || t.contains("rad") ||
               t.contains("bike") || t.contains("swim") || t.contains("walk") ||
               t.contains("cardio") || t.contains("cycl")
    }

    private var zyklusTrendEntryCard: some View {
        let completed = records.filter { $0.calculatedLength != nil && !$0.isSeed }
        let last3 = completed.suffix(3).compactMap(\.calculatedLength)
        let avg3: Int? = last3.isEmpty ? nil : last3.reduce(0,+) / last3.count

        let last6 = completed.suffix(6).compactMap(\.calculatedLength)
        let prev3 = last6.count >= 6 ? Array(last6.prefix(3)) : nil
        let prevAvg: Int? = prev3.map { $0.reduce(0,+) / $0.count }
        let delta: Int? = avg3.flatMap { a in prevAvg.map { a - $0 } }

        return Button { showingZyklusTrend = true } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(Color.purple.opacity(0.14))
                            .frame(width: 44, height: 44)
                        Image(systemName: "arrow.trianglehead.2.clockwise")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(Color.purple.opacity(0.85))
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Zykluslängen-Trend")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        Text(
                            completed.isEmpty
                                ? "Noch keine abgeschlossenen Zyklen."
                                : "Durchschnitt deiner letzten Zyklen"
                        )
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineSpacing(2)
                    }
                }
                .padding(16)

                if let avg = avg3 {
                    HStack(spacing: 0) {
                        // Big number
                        VStack(spacing: 2) {
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Text("\(avg)")
                                    .font(.system(size: 36, weight: .heavy, design: .rounded))
                                    .foregroundStyle(Color.purple.opacity(0.9))
                                Text("Tage")
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color.purple.opacity(0.7))
                            }
                            Text("Durchschnitt (Letzte \(min(last3.count, 3)))")
                                .font(.caption2.weight(.medium)).fontDesign(.rounded)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)

                        Divider().frame(height: 44)

                        // Trend vs previous
                        VStack(spacing: 3) {
                            if let d = delta {
                                let icon = d > 0 ? "arrow.up" : d < 0 ? "arrow.down" : "minus"
                                let color: Color = d == 0 ? .secondary : (abs(d) <= 1 ? Color(red:0.18,green:0.61,blue:0.44) : .orange)
                                Image(systemName: icon)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(color)
                                Text(d == 0 ? "Stabil" : String(format: "%+d Tage", d))
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(color)
                            } else {
                                Text("–")
                                    .font(.system(size: 18, weight: .bold, design: .rounded))
                                    .foregroundStyle(.secondary)
                            }
                            Text("VS VORHERIGE")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.secondary)
                                .tracking(0.5)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 12)
                }

                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Text("ALLE ZYKLEN")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .tracking(0.6)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.purple.opacity(0.8))
                    .frame(width: 4)
                    .padding(.vertical, 12)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.purple.opacity(0.12), lineWidth: 1)
            }
            .shadow(color: Color.purple.opacity(0.07), radius: 14, x: 0, y: 5)
        }
        .buttonStyle(.plain)
    }

    private var heatmapPreviewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(String(localized: "insights.heatmap.title", defaultValue: "Trainingsaktivität"))
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Button {
                    showingHeatmap = true
                } label: {
                    Text(String(localized: "insights.heatmap.details", defaultValue: "Details"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                }
                .buttonStyle(.plain)
            }

            WorkoutHeatmapView(workouts: workouts, weeksToShow: 4)
        }
        .padding(16)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                .strokeBorder(Color.orange.opacity(0.10), lineWidth: 1)
        }
    }

    private var stimmungsverlaufEntryCard: some View {
        // Build phase→entries mapping via DailyHealthContext dates
        let cal = Calendar.current
        let phaseDayMap: [Date: CyclePhase] = Dictionary(
            uniqueKeysWithValues: dailyHealthContexts.compactMap { ctx -> (Date, CyclePhase)? in
                guard let p = ctx.phase else { return nil }
                return (cal.startOfDay(for: ctx.date), p)
            }
        )

        func moodEmoji(for phase: CyclePhase) -> String {
            let phaseEntries = entries.filter {
                phaseDayMap[cal.startOfDay(for: $0.date)] == phase
            }
            let fatigueCount = phaseEntries.filter { $0.symptoms.contains(.fatigue) }.count
            if phaseEntries.count >= 3 && fatigueCount > phaseEntries.count / 2 { return "😴" }
            let negCount = phaseEntries.filter {
                $0.mood == .irritable || $0.mood == .anxious || $0.mood == .sensitive
            }.count
            if phaseEntries.count >= 3 && negCount > phaseEntries.count / 2 { return "😤" }
            let posCount = phaseEntries.filter {
                $0.mood == .energized || $0.mood == .happy
            }.count
            if phaseEntries.count >= 3 && posCount > phaseEntries.count / 2 {
                return phase == .follicular || phase == .ovulation ? "✨" : "😊"
            }
            let energies = phaseEntries.compactMap(\.energyLevel)
            if !energies.isEmpty {
                let avg = energies.reduce(0,+) / energies.count
                if avg >= 4 { return phase == .follicular || phase == .ovulation ? "✨" : "😊" }
                if avg <= 2 { return "😴" }
            }
            switch phase {
            case .menstruation: return "😌"
            case .follicular:   return "✨"
            case .ovulation:    return "😊"
            case .luteal:       return "😴"
            }
        }

        // Intelligent insight text
        let peakPhase: CyclePhase? = {
            let scored = CyclePhase.allCases.compactMap { phase -> (CyclePhase, Double)? in
                let ents = entries.filter { phaseDayMap[cal.startOfDay(for: $0.date)] == phase }
                let vals = ents.compactMap(\.energyLevel)
                guard vals.count >= 2 else { return nil }
                return (phase, Double(vals.reduce(0,+)) / Double(vals.count))
            }
            return scored.max(by: { $0.1 < $1.1 })?.0
        }()

        let fatiguePhase: CyclePhase? = {
            CyclePhase.allCases.max { a, b in
                let fa = entries.filter { phaseDayMap[cal.startOfDay(for: $0.date)] == a && $0.symptoms.contains(.fatigue) }.count
                let fb = entries.filter { phaseDayMap[cal.startOfDay(for: $0.date)] == b && $0.symptoms.contains(.fatigue) }.count
                return fa < fb
            }
        }()

        let insightText: String = {
            if let peak = peakPhase, let tired = fatiguePhase, peak != tired {
                return "Dein Mood-Peak liegt meistens in der \(peak.localizedName). In der \(tired.localizedName) trackst du häufiger Müdigkeit."
            } else if let peak = peakPhase {
                return "Deine Energie ist in der \(peak.localizedName) am höchsten."
            } else {
                return "Logge mehr Tage um Muster in deiner Stimmung zu entdecken."
            }
        }()

        let hasData = !entries.isEmpty

        return Button { showingStimmungsverlauf = true } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(Color.pink.opacity(0.14))
                            .frame(width: 44, height: 44)
                        Image(systemName: "face.smiling.fill")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(Color.pink.opacity(0.85))
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Stimmungsverlauf")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        Text(insightText)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .lineSpacing(2)
                    }
                }
                .padding(16)

                if hasData {
                    // W1–W4 emoji row
                    HStack(spacing: 0) {
                        ForEach(Array(CyclePhase.allCases.enumerated()), id: \.offset) { idx, phase in
                            VStack(spacing: 4) {
                                Text(moodEmoji(for: phase))
                                    .font(.system(size: 22))
                                Text("W\(idx + 1)")
                                    .font(.caption.weight(.bold)).fontDesign(.rounded)
                                    .foregroundStyle(phase.accentColor.opacity(0.8))
                                    .tracking(0.3)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 14)
                }

                HStack {
                    Spacer()
                    HStack(spacing: 4) {
                        Text("DETAILS")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .tracking(0.6)
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.pink.opacity(0.8))
                    .frame(width: 4)
                    .padding(.vertical, 12)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color.pink.opacity(0.12), lineWidth: 1)
            }
            .shadow(color: Color.pink.opacity(0.07), radius: 14, x: 0, y: 5)
        }
        .buttonStyle(.plain)
    }

    private var gewichtTrendEntryCard: some View {
        let weightCount = metrics.filter { $0.weight != nil }.count
        return Button {
            showingGewichtTrend = true
        } label: {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color.teal.opacity(0.12))
                        .frame(width: 44, height: 44)
                    Image(systemName: "scalemass")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.teal)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(String(localized: "insights.weighttrend.title", defaultValue: "Gewichtstrend"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(
                        weightCount > 0
                            ? String(format: String(localized: "insights.weighttrend.count", defaultValue: "%d Messungen"), weightCount)
                            : String(localized: "insights.weighttrend.empty", defaultValue: "Noch keine Messungen")
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary.opacity(0.5))
            }
            .padding(16)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                    .strokeBorder(Color.teal.opacity(0.10), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }

    private var feedbackHintCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "checkmark.bubble")
                .font(.title2.weight(.semibold))
                .foregroundStyle(.purple)
                .frame(width: 44)

            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "insights.feedback.hint.title", defaultValue: "Trefferquote noch nicht verfügbar"))
                    .font(.subheadline.weight(.semibold))
                Text(String(localized: "insights.feedback.hint.subtitle", defaultValue: "Gib nach dem Training Feedback (zu intensiv / genau richtig / zu leicht), um deine persönliche Trefferquote zu sehen."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppDesign.Spacing.cardPadding)
        .background(Color.purple.opacity(0.06), in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                .strokeBorder(Color.purple.opacity(0.12), lineWidth: 1)
        }
    }

    @ViewBuilder private var patternsContent: some View {
        if purchaseManager.isPremium {
            if viewModel.personalInsights.isEmpty {
                personalInsightsActivationCard
            } else {
                PersonalInsightsSection(insights: viewModel.personalInsights)
            }
            if viewModel.feedbackAccuracy.isEmpty {
                feedbackHintCard
            } else {
                FeedbackAccuracySection(accuracies: viewModel.feedbackAccuracy)
            }
            let totalWorkouts = viewModel.workoutByPhase.reduce(0) { $0 + $1.workouts }
            if totalWorkouts > 0 {
                WorkoutPhaseChart(points: viewModel.workoutByPhase)
            }
            SymptomPatternsSection(
                patterns: viewModel.symptomPatterns,
                cycleCount: viewModel.symptomDataCycleCount,
                onSelect: { selectedMuster = $0 }
            )
            stimmungsverlaufEntryCard
        } else {
            premiumGateCard(
                icon: "chart.line.uptrend.xyaxis",
                title: String(localized: "insights.gate.patterns.title", defaultValue: "Persönliche Muster"),
                subtitle: String(localized: "insights.gate.patterns.subtitle", defaultValue: "Entdecke deine Trainings- und Symptommuster über den Zyklus — für Premium-Nutzer.")
            )
        }
    }

    @ViewBuilder private var progressContent: some View {
        if purchaseManager.isPremium {
            if !viewModel.mesoBlocks.isEmpty {
                MesozyclusView(blocks: viewModel.mesoBlocks)
            }
            if let comparison = viewModel.cycleComparison {
                CycleComparisonSection(comparison: comparison)
            }
            zyklusTrendEntryCard
            WeightTrendSection(points: viewModel.weightChartPoints)
            gewichtTrendEntryCard
            heatmapPreviewCard
            if let metrics = viewModel.performanceMetrics {
                PerformanceMetricsView(metrics: metrics)
            }
            if !viewModel.cycleBlueprint.isEmpty {
                CycleBlueprintView(phases: viewModel.cycleBlueprint)
            }
            if !viewModel.cycleEvents.isEmpty {
                CycleIntelligenceView(events: viewModel.cycleEvents)
            }
            if let rec = viewModel.smartRecommendation,
               let insight = viewModel.currentPhaseInsight {
                RecommendationCard(rec: rec, phase: insight.phase)
            }
        } else {
            premiumGateCard(
                icon: "chart.bar.doc.horizontal",
                title: String(localized: "insights.gate.progress.title", defaultValue: "Entwicklung"),
                subtitle: String(localized: "insights.gate.progress.subtitle", defaultValue: "Zyklusvergleich, Gewichtstrend und Periodisierungs-Blöcke — für Premium-Nutzer.")
            )
        }
    }

    private func premiumGateCard(icon: String, title: String, subtitle: String) -> some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(Color.purple.opacity(0.12))
                    .frame(width: 64, height: 64)
                Image(systemName: icon)
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(.purple)
            }

            VStack(spacing: 8) {
                Text(title)
                    .font(.title3.weight(.semibold))
                    .multilineTextAlignment(.center)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                isShowingPaywall = true
            } label: {
                Label(
                    String(localized: "insights.gate.cta", defaultValue: "Jetzt freischalten"),
                    systemImage: "crown.fill"
                )
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(
                    LinearGradient(
                        colors: [.purple, .pink.opacity(0.8)],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    in: Capsule()
                )
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .padding(.horizontal, AppDesign.Spacing.cardPadding)
        .background(
            AppDesign.Palette.cardBackground,
            in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                .strokeBorder(Color.purple.opacity(0.15), lineWidth: 1)
        }
    }
}

// MARK: - Prediction Accuracy Card

private struct PredictionAccuracyCard: View {
    let accuracy: InsightsViewModel.PredictionAccuracy

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "scope")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(qualityColor)
                Text(String(localized: "insights.accuracy.title", defaultValue: "Vorhersagegenauigkeit"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Spacer()
                Text(qualityLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(qualityColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(qualityColor.opacity(0.12), in: Capsule())
            }

            let formattedDays = String(format: "%.1f", accuracy.averageDeviationDays)
            Text(String(format: String(localized: "insights.accuracy.average", defaultValue: "Im Durchschnitt %@ Tage daneben"), formattedDays))
                .font(.title3.weight(.bold))
                .foregroundStyle(.primary)

            Text(String(format: String(localized: "insights.accuracy.basedOn", defaultValue: "Basierend auf %d Vorhersagen"), accuracy.predictionCount))
                .font(.caption)
                .foregroundStyle(.secondary)

            if accuracy.quality == .building {
                Text(String(localized: "insights.accuracy.hint", defaultValue: "Mit mehr Daten wird es präziser."))
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppDesign.Spacing.cardPadding)
        .background(
            AppDesign.Palette.cardBackground,
            in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                .strokeBorder(qualityColor.opacity(0.1), lineWidth: 1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            String(format: String(localized: "insights.accuracy.a11y", defaultValue: "Vorhersagegenauigkeit: %@, im Durchschnitt %.1f Tage daneben, basierend auf %d Vorhersagen."), qualityLabel, accuracy.averageDeviationDays, accuracy.predictionCount)
        )
    }

    private var qualityColor: Color {
        switch accuracy.quality {
        case .veryPrecise: return .green
        case .good: return .yellow
        case .building: return .orange
        }
    }

    private var qualityLabel: String {
        switch accuracy.quality {
        case .veryPrecise: return String(localized: "insights.accuracy.label.veryPrecise", defaultValue: "Sehr präzise")
        case .good: return String(localized: "insights.accuracy.label.good", defaultValue: "Gut")
        case .building: return String(localized: "insights.accuracy.label.building", defaultValue: "Noch im Aufbau")
        }
    }
}

// MARK: - Cycle Comparison Section

private struct CycleComparisonSection: View {
    let comparison: InsightsViewModel.CycleComparison

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "chart.bar.doc.horizontal")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.blue)
                Text(String(localized: "insights.comparison.title", defaultValue: "Zyklusvergleich"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
            }

            columnHeaders

            Divider()

            VStack(spacing: 10) {
                row(
                    label: String(localized: "insights.comparison.row.length", defaultValue: "Zykluslänge"),
                    current: comparison.current.length.map { "\($0)d" },
                    last: comparison.last.length.map { "\($0)d" },
                    avg: comparison.average?.length.map { "\($0)d" },
                    currentVal: comparison.current.length.map(Double.init),
                    lastVal: comparison.last.length.map(Double.init),
                    higherIsBetter: false
                )
                row(
                    label: String(localized: "insights.comparison.row.period", defaultValue: "Periodendauer"),
                    current: "\(comparison.current.periodDuration)d",
                    last: "\(comparison.last.periodDuration)d",
                    avg: comparison.average.map { "\($0.periodDuration)d" },
                    currentVal: Double(comparison.current.periodDuration),
                    lastVal: Double(comparison.last.periodDuration),
                    higherIsBetter: false
                )
                row(
                    label: String(localized: "insights.comparison.row.workouts", defaultValue: "Trainings"),
                    current: "\(comparison.current.workoutCount)",
                    last: "\(comparison.last.workoutCount)",
                    avg: comparison.average.map { "\($0.workoutCount)" },
                    currentVal: Double(comparison.current.workoutCount),
                    lastVal: Double(comparison.last.workoutCount),
                    higherIsBetter: true
                )
                row(
                    label: String(localized: "insights.comparison.row.energy", defaultValue: "Ø Energie"),
                    current: comparison.current.averageEnergy.map { String(format: "%.1f", $0) },
                    last: comparison.last.averageEnergy.map { String(format: "%.1f", $0) },
                    avg: comparison.average?.averageEnergy.map { String(format: "%.1f", $0) },
                    currentVal: comparison.current.averageEnergy,
                    lastVal: comparison.last.averageEnergy,
                    higherIsBetter: true
                )
                row(
                    label: String(localized: "insights.comparison.row.rpe", defaultValue: "Ø RPE"),
                    current: comparison.current.averageRPE.map { String(format: "%.1f", $0) },
                    last: comparison.last.averageRPE.map { String(format: "%.1f", $0) },
                    avg: comparison.average?.averageRPE.map { String(format: "%.1f", $0) },
                    currentVal: comparison.current.averageRPE,
                    lastVal: comparison.last.averageRPE,
                    higherIsBetter: nil
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppDesign.Spacing.cardPadding)
        .background(
            AppDesign.Palette.cardBackground,
            in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "insights.comparison.a11y", defaultValue: "Zyklusvergleich: aktueller Zyklus im Vergleich zum letzten und dem Durchschnitt."))
    }

    private var columnHeaders: some View {
        HStack {
            Text("").frame(maxWidth: .infinity, alignment: .leading)
            Text(comparison.current.label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.blue)
                .frame(width: 56, alignment: .center)
            Text(comparison.last.label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 56, alignment: .center)
            if let avg = comparison.average {
                Text(avg.label)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 40, alignment: .center)
            }
        }
    }

    @ViewBuilder
    private func row(
        label: String,
        current: String?,
        last: String?,
        avg: String?,
        currentVal: Double?,
        lastVal: Double?,
        higherIsBetter: Bool?
    ) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(current ?? "–")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(width: 56, alignment: .center)
            HStack(spacing: 2) {
                Text(last ?? "–")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                let arrow = trendArrow(current: currentVal, last: lastVal)
                if !arrow.isEmpty {
                    Text(arrow)
                        .font(.caption2)
                        .foregroundStyle(trendColor(current: currentVal, last: lastVal, higherIsBetter: higherIsBetter))
                }
            }
            .frame(width: 56, alignment: .center)
            if comparison.average != nil {
                Text(avg ?? "–")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 40, alignment: .center)
            }
        }
    }

    private func trendArrow(current: Double?, last: Double?) -> String {
        guard let c = current, let l = last else { return "" }
        let diff = c - l
        if abs(diff) < 0.5 { return "→" }
        return diff > 0 ? "↑" : "↓"
    }

    private func trendColor(current: Double?, last: Double?, higherIsBetter: Bool?) -> Color {
        guard let c = current, let l = last else { return .clear }
        let diff = c - l
        if abs(diff) < 0.5 { return .secondary }
        guard let better = higherIsBetter else { return .secondary }
        return (diff > 0) == better ? .green : .orange
    }
}

// MARK: - Weight Trend Section

private struct WeightTrendSection: View {
    let points: [InsightsViewModel.WeightChartPoint]

    private let minimumPoints = 5

    var body: some View {
        if points.count < minimumPoints {
            emptyState
        } else {
            chartCard
        }
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.system(size: 28, weight: .medium))
                .foregroundStyle(.secondary)
            Text(String(localized: "insights.weightTrend.empty.title", defaultValue: "Noch zu wenig Gewichtsdaten"))
                .font(.subheadline.weight(.semibold))
            Text(String(localized: "insights.weightTrend.empty.hint", defaultValue: "Logge mindestens 5 Gewichtsmessungen, um deinen Verlauf hier zu sehen."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(AppDesign.Spacing.cardPadding)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
    }

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "insights.weightTrend.title", defaultValue: "Gewichtsverlauf"))
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(1.0)
                .padding(.leading, 4)

            weightChart
                .frame(height: 180)

            phaseLegend
        }
        .padding(AppDesign.Spacing.cardPadding)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
    }

    private var weightChart: some View {
        let minY = (points.map(\.weightKg).min() ?? 60) - 1
        let maxY = (points.map(\.weightKg).max() ?? 80) + 1

        return Chart {
            phaseBackgrounds
            trendLine
            dataPoints
        }
        .chartYScale(domain: minY...maxY)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 7)) { _ in
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                    .font(.caption2)
                AxisGridLine()
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisValueLabel {
                    if let kg = value.as(Double.self) {
                        Text(String(format: "%.1f", kg))
                            .font(.caption2)
                    }
                }
                AxisGridLine()
            }
        }
    }

    @ChartContentBuilder
    private var phaseBackgrounds: some ChartContent {
        let grouped = groupedPhaseRanges()
        ForEach(Array(grouped.enumerated()), id: \.offset) { _, segment in
            RectangleMark(
                xStart: .value("Start", segment.start),
                xEnd: .value("End", segment.end),
                yStart: nil,
                yEnd: nil
            )
            .foregroundStyle(segment.phase.accentColor.opacity(0.10))
        }
    }

    @ChartContentBuilder
    private var trendLine: some ChartContent {
        ForEach(points) { point in
            LineMark(
                x: .value("Datum", point.date),
                y: .value("Gewicht", point.weightKg)
            )
            .foregroundStyle(Color.primary.opacity(0.5))
            .interpolationMethod(.catmullRom)
        }
    }

    @ChartContentBuilder
    private var dataPoints: some ChartContent {
        ForEach(points) { point in
            PointMark(
                x: .value("Datum", point.date),
                y: .value("Gewicht", point.weightKg)
            )
            .foregroundStyle(point.phase.accentColor)
            .symbol(point.isBloated ? .diamond : .circle)
            .symbolSize(point.isBloated ? 80 : 50)
        }
    }

    private var phaseLegend: some View {
        HStack(spacing: 12) {
            ForEach(CyclePhase.allCases, id: \.self) { phase in
                HStack(spacing: 4) {
                    Circle()
                        .fill(phase.accentColor)
                        .frame(width: 8, height: 8)
                    Text(phase.localizedName)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            HStack(spacing: 4) {
                Image(systemName: "diamond.fill")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(String(localized: "insights.weightTrend.bloated", defaultValue: "Blähungen"))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private struct PhaseSegment {
        let phase: CyclePhase
        let start: Date
        let end: Date
    }

    private func groupedPhaseRanges() -> [PhaseSegment] {
        guard let firstDate = points.first?.date, let lastDate = points.last?.date else { return [] }
        var segments: [PhaseSegment] = []
        var i = 0
        while i < points.count {
            let phase = points[i].phase
            let start = points[i].date
            var end = points[i].date
            var j = i + 1
            while j < points.count && points[j].phase == phase {
                end = points[j].date
                j += 1
            }
            if j < points.count {
                end = points[j].date
            } else {
                end = lastDate
            }
            segments.append(PhaseSegment(phase: phase, start: start == firstDate ? firstDate : start, end: end))
            i = j > i ? j : i + 1
        }
        return segments
    }
}

// MARK: - Workout Phase Chart

private struct WorkoutPhaseChart: View {
    let points: [InsightsViewModel.WorkoutPhasePoint]

    @State private var selectedPoint: InsightsViewModel.WorkoutPhasePoint?

    /// Gesamt-Ø RPE über alle Phasen mit RPE-Daten
    private var overallAverageRPE: Double? {
        let values = points.compactMap(\.averageRPE)
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    /// Phase mit dem höchsten Ø RPE
    private var bestRPEPhase: CyclePhase? {
        points
            .compactMap { p -> (CyclePhase, Double)? in
                guard let rpe = p.averageRPE else { return nil }
                return (p.phase, rpe)
            }
            .max(by: { $0.1 < $1.1 })
            .map(\.0)
    }

    private var maxWorkouts: Int {
        points.map(\.workouts).max() ?? 1
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "insights.workoutChart.title", defaultValue: "Training nach Phase"))
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(1.0)
                .padding(.leading, 4)

            HStack(alignment: .bottom, spacing: 12) {
                ForEach(points) { point in
                    WorkoutPhaseBar(
                        point: point,
                        maxWorkouts: maxWorkouts,
                        isBestRPE: point.phase == bestRPEPhase
                    )
                    .onTapGesture {
                        selectedPoint = point
                    }
                }
            }
            .frame(height: 160)
            .padding(.horizontal, 4)
        }
        .padding(AppDesign.Spacing.cardPadding)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
        .sheet(item: $selectedPoint) { point in
            WorkoutPhaseDetailSheet(point: point, overallAverageRPE: overallAverageRPE)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }
}

private struct WorkoutPhaseBar: View {
    let point: InsightsViewModel.WorkoutPhasePoint
    let maxWorkouts: Int
    let isBestRPE: Bool

    private var barHeight: CGFloat {
        guard maxWorkouts > 0 else { return 4 }
        return max(4, CGFloat(point.workouts) / CGFloat(maxWorkouts) * 100)
    }

    var body: some View {
        VStack(spacing: 6) {
            // "Beste Phase" Badge
            if isBestRPE {
                Text(String(localized: "insights.workoutChart.best", defaultValue: "Beste"))
                    .font(.caption.weight(.bold)).fontDesign(.rounded)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(point.phase.accentColor, in: Capsule())
            } else {
                Color.clear.frame(height: 18)
            }

            Spacer(minLength: 0)

            // Ø RPE Label
            if let rpe = point.averageRPE {
                Text(String(format: "RPE %.1f", rpe))
                    .font(.caption2.weight(.semibold)).fontDesign(.rounded)
                    .foregroundStyle(point.phase.accentColor)
            }

            // Bar
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(point.phase.accentColor.opacity(point.workouts > 0 ? 0.85 : 0.15))
                .frame(height: barHeight)
                .overlay(alignment: .top) {
                    if point.workouts > 0 {
                        Text("\(point.workouts)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.top, 6)
                    }
                }

            // Phase Label
            Text(point.phase.localizedName)
                .font(.caption2.weight(.semibold)).fontDesign(.rounded)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            // Ø Kcal
            if let kcal = point.averageEnergyKcal, point.workouts > 0 {
                Text(String(format: "%.0f kcal", kcal))
                    .font(.caption2.weight(.medium)).fontDesign(.rounded)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
}

// MARK: - Phase Detail Sheet

private struct WorkoutPhaseDetailSheet: View {
    let point: InsightsViewModel.WorkoutPhasePoint
    let overallAverageRPE: Double?

    @Environment(\.dismiss) private var dismiss

    private var feelTotal: Int { point.strongCount + point.normalCount + point.weakCount }

    private var rpeComparison: String? {
        guard let rpe = point.averageRPE, let avg = overallAverageRPE else { return nil }
        let diff = rpe - avg
        if abs(diff) < 0.2 { return String(localized: "insights.phase.rpe.onpar", defaultValue: "Entspricht deinem Durchschnitt") }
        let formatted = String(format: "%.1f", abs(diff))
        if diff > 0 {
            return String(format: String(localized: "insights.phase.rpe.higher", defaultValue: "+%@ vs. dein Ø — du strengst dich hier mehr an"), formatted)
        } else {
            return String(format: String(localized: "insights.phase.rpe.lower", defaultValue: "-%@ vs. dein Ø — diese Phase fühlt sich leichter an"), formatted)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                // Header
                HStack(spacing: 14) {
                    Circle()
                        .fill(point.phase.accentColor.opacity(0.15))
                        .frame(width: 52, height: 52)
                        .overlay {
                            Image(systemName: point.phase.symbolName)
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(point.phase.accentColor)
                        }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(point.phase.localizedName)
                            .font(.title2.weight(.bold))
                        Text(point.phase.heroSummary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }

                // Kennzahlen
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    DetailStatCard(
                        label: String(localized: "insights.phase.stat.workouts", defaultValue: "Trainings"),
                        value: "\(point.workouts)",
                        icon: "dumbbell.fill",
                        color: point.phase.accentColor
                    )
                    DetailStatCard(
                        label: String(localized: "insights.phase.stat.duration", defaultValue: "Ø Dauer"),
                        value: point.workouts > 0 ? "\(Int(point.averageDurationMinutes)) min" : "—",
                        icon: "clock.fill",
                        color: point.phase.accentColor
                    )
                    DetailStatCard(
                        label: String(localized: "insights.phase.stat.rpe", defaultValue: "Ø RPE"),
                        value: point.averageRPE.map { String(format: "%.1f", $0) } ?? "—",
                        icon: "gauge.with.dots.needle.67percent",
                        color: point.phase.accentColor
                    )
                    DetailStatCard(
                        label: String(localized: "insights.phase.stat.topSessions", defaultValue: "Top-Sessions"),
                        value: "\(point.topSessions)",
                        icon: "bolt.fill",
                        color: point.phase.accentColor
                    )
                }

                // RPE-Vergleich
                if let comparison = rpeComparison {
                    HStack(spacing: 10) {
                        Image(systemName: "chart.bar.xaxis")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(point.phase.accentColor)
                        Text(comparison)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(point.phase.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }

                // Körpergefühl-Verteilung
                if feelTotal > 0 {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "insights.phase.feel.title", defaultValue: "Körpergefühl"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        HStack(spacing: 8) {
                            FeelBar(label: String(localized: "workout.feel.strong", defaultValue: "Stark"),
                                    count: point.strongCount, total: feelTotal, color: .green)
                            FeelBar(label: String(localized: "workout.feel.normal", defaultValue: "Normal"),
                                    count: point.normalCount, total: feelTotal, color: .blue)
                            FeelBar(label: String(localized: "workout.feel.weak", defaultValue: "Schwach"),
                                    count: point.weakCount, total: feelTotal, color: .orange)
                        }
                    }
                }
            }
            .padding(24)
        }
    }
}

private struct DetailStatCard: View {
    let label: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct FeelBar: View {
    let label: String
    let count: Int
    let total: Int
    let color: Color

    private var percent: Int { total > 0 ? Int(Double(count) / Double(total) * 100) : 0 }

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(color.opacity(count > 0 ? 0.8 : 0.1))
                        .frame(height: max(4, geo.size.height * CGFloat(percent) / 100))
                }
            }
            .frame(height: 60)

            Text("\(percent)%")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(label)
                .font(.caption2.weight(.medium)).fontDesign(.rounded)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct WeightContextSection: View {
    let summary: BodyMetricAnalyzer.Summary

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "body.weight.summary.title", defaultValue: "Gewichts-Kontext"))
                .font(.headline)
                .padding(.leading, 4)

            BodyWeightContextCard(summary: summary)
        }
    }
}

// MARK: - NEW: Personal Insights Section
struct PersonalInsightsSection: View {
    let insights: [InsightsViewModel.PersonalInsight]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "insight.personal.sectionTitle", defaultValue: "Persönliche Analysen"))
                .font(.headline)
                .padding(.leading, 4)
            
            VStack(spacing: 12) {
                ForEach(insights) { insight in
                    HStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(insight.color.opacity(0.1))
                                .frame(width: 48, height: 48)
                            
                            Image(systemName: insight.icon)
                                .foregroundStyle(insight.color)
                                .font(.system(size: 20, weight: .semibold))
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(insight.title)
                                .font(.subheadline.weight(.bold))
                            
                            Text(insight.message)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(3)
                        }
                        
                        Spacer()
                    }
                    .padding(16)
                    .background(AppDesign.Palette.cardBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24)
                            .stroke(insight.importance == .high ? insight.color.opacity(0.2) : Color.clear, lineWidth: 1.5)
                    )
                }
            }
        }
    }
}

// MARK: - Mesozyklus View

private struct MesozyclusView: View {
    let blocks: [InsightsViewModel.MesoBlock]

    private var totalDays: Int { blocks.reduce(0) { $0 + $1.durationDays } }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(String(localized: "insights.meso.title", defaultValue: "Trainingsplan nach Zyklus"))
                    .font(.headline)
                    .padding(.leading, 4)
                Spacer()
                Text("\(totalDays) Tage")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            // Phase proportion bar
            proportionBar

            // Block cards
            ForEach(blocks) { block in
                blockCard(for: block)
            }
        }
    }

    private var proportionBar: some View {
        GeometryReader { geo in
            HStack(spacing: 2) {
                ForEach(blocks) { block in
                    let width = geo.size.width * CGFloat(block.durationDays) / CGFloat(max(1, totalDays))
                    Capsule()
                        .fill(block.phase.accentColor.opacity(block.isCurrentBlock ? 1.0 : 0.35))
                        .frame(width: width, height: 8)
                }
            }
        }
        .frame(height: 8)
    }

    private func blockCard(for block: InsightsViewModel.MesoBlock) -> some View {
        HStack(spacing: 14) {
            // Phase color indicator
            RoundedRectangle(cornerRadius: 4)
                .fill(block.phase.accentColor)
                .frame(width: 4)
                .frame(maxHeight: .infinity)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(block.phase.localizedName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(block.phase.accentColor)

                    Text("T\(block.cycleDayStart)–T\(block.cycleDayEnd)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)

                    Spacer()

                    if block.isCurrentBlock {
                        Text(String(localized: "insights.meso.current", defaultValue: "Aktuell"))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(block.phase.accentColor)
                            .clipShape(Capsule())
                    }
                }

                Text(block.focusLabel)
                    .font(.subheadline.weight(.bold))

                Text(block.trainingDirective)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(14)
        .background(AppDesign.Palette.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(block.isCurrentBlock ? block.phase.accentColor.opacity(0.3) : Color.clear, lineWidth: 1.5)
        )
    }
}

// MARK: - Symptom Patterns Section

private struct SymptomPatternsSection: View {
    let patterns: [InsightsViewModel.SymptomPattern]
    let cycleCount: Int
    var onSelect: ((InsightsViewModel.SymptomPattern) -> Void)? = nil

    private let minimumCycles = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "insights.symptom.sectionTitle", defaultValue: "Symptom-Muster"))
                .font(.headline)
                .padding(.leading, 4)

            if cycleCount < minimumCycles {
                zeroStateCard
            } else if patterns.isEmpty {
                noPatternsCard
            } else {
                ForEach(patterns) { pattern in
                    Button {
                        onSelect?(pattern)
                    } label: {
                        symptomCard(for: pattern)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var zeroStateCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "chart.dots.scatter")
                .font(.title2)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "insights.symptom.zeroState.title", defaultValue: "Noch keine Muster erkennbar"))
                    .font(.subheadline.weight(.semibold))
                let remaining = minimumCycles - cycleCount
                Text(String(format: String(localized: "insights.symptom.zeroState.body", defaultValue: "Noch %d Zyklen mit Symptom-Daten bis zur Mustererkennung."), remaining))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(16)
        .background(AppDesign.Palette.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var noPatternsCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "checkmark.circle")
                .font(.title2)
                .foregroundStyle(.green)
            Text(String(localized: "insights.symptom.noPatterns", defaultValue: "Keine wiederkehrenden Symptom-Muster gefunden."))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(16)
        .background(AppDesign.Palette.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func symptomCard(for pattern: InsightsViewModel.SymptomPattern) -> some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.purple.opacity(0.1))
                    .frame(width: 48, height: 48)
                Image(systemName: symptomSymbol(pattern.symptom))
                    .foregroundStyle(Color.purple)
                    .font(.system(size: 20, weight: .semibold))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(pattern.symptom.localizedName)
                    .font(.subheadline.weight(.bold))
                Text(String(format: String(
                    localized: "insights.symptom.pattern.body",
                    defaultValue: "Tritt typischerweise an Tag %d–%d auf (%d von %d Zyklen)"
                ), pattern.peakWindowStart, pattern.peakWindowEnd, pattern.matchingCycles, pattern.totalCycles))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("\(Int(pattern.frequency * 100))%")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.purple)
        }
        .padding(16)
        .background(AppDesign.Palette.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color.purple.opacity(0.15), lineWidth: 1.5)
        )
    }

    private func symptomSymbol(_ symptom: Symptom) -> String {
        switch symptom {
        case .cramps: return "bolt.heart.fill"
        case .bloating: return "water.waves"
        case .headache: return "brain.head.profile"
        case .backPain: return "figure.walk"
        case .breastTenderness: return "heart.fill"
        case .fatigue: return "moon.zzz.fill"
        case .acne: return "face.dashed"
        case .nausea: return "waveform.path.ecg"
        }
    }
}

// MARK: - A) Coach Hero Card
struct CoachHeroCard: View {
    let insight: InsightsViewModel.CoachInsight
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(insight.phase.localizedName.uppercased())
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(.ultraThinMaterial, in: Capsule())
                    
                    Text(insight.title)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Image(systemName: "sparkles")
                    .font(.largeTitle)
                    .foregroundStyle(.white.opacity(0.3))
            }
            
            Text(insight.message)
                .font(.body.weight(.medium))
                .foregroundStyle(.white.opacity(0.9))
                .lineSpacing(4)
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                insight.phase.accentColor
                
                GeometryReader { geo in
                    Circle()
                        .fill(.white.opacity(0.2))
                        .blur(radius: 60)
                        .offset(x: -geo.size.width/3, y: -geo.size.height/3)
                    
                    Circle()
                        .fill(insight.phase.secondaryColor)
                        .blur(radius: 40)
                        .offset(x: geo.size.width/2, y: geo.size.height/2)
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: AppDesign.Radius.hero, style: .continuous))
        .shadow(color: insight.phase.accentColor.opacity(0.3), radius: 15, x: 0, y: 10)
    }
}

// MARK: - NEW: Energy Forecast Chart
struct EnergyForecastChart: View {
    let points: [InsightsViewModel.EnergyPoint]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "insight.energy.title", defaultValue: "Zyklus-Energie"))
                .font(.headline)
                .padding(.leading, 4)
            
            Chart {
                ForEach(points) { point in
                    LineMark(
                        x: .value("Day", point.dayIndex),
                        y: .value("Energy", point.energyScore)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [point.phase.accentColor.opacity(0.6), point.phase.accentColor],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round))
                    
                    AreaMark(
                        x: .value("Day", point.dayIndex),
                        y: .value("Energy", point.energyScore)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [point.phase.accentColor.opacity(0.2), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    
                    if point.isCurrentDay {
                        PointMark(
                            x: .value("Day", point.dayIndex),
                            y: .value("Energy", point.energyScore)
                        )
                        .symbol {
                            Circle()
                                .fill(.white)
                                .frame(width: 12, height: 12)
                                .shadow(radius: 4)
                                .overlay(
                                    Circle()
                                        .stroke(point.phase.accentColor, lineWidth: 3)
                                )
                        }
                    }
                }
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .frame(height: 100)
            .padding(16)
            .background(AppDesign.Palette.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.03), radius: 5, x: 0, y: 2)
        }
    }
}

// MARK: - B) Performance Metrics
struct PerformanceMetricsView: View {
    let metrics: InsightsViewModel.PerformanceMetrics
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(String(localized: "insight.performance.title", defaultValue: "Performance Level"))
                .font(.headline)
                .padding(.leading, 4)
            
            HStack(spacing: 12) {
                MetricPill(
                    label: String(localized: "metric.strength", defaultValue: "Kraft"),
                    value: metrics.strength,
                    color: .red
                )
                MetricPill(
                    label: String(localized: "metric.endurance", defaultValue: "Ausdauer"),
                    value: metrics.endurance,
                    color: .blue
                )
                MetricPill(
                    label: String(localized: "metric.recovery", defaultValue: "Erholung"),
                    value: metrics.recovery,
                    color: .green
                )
            }
        }
    }
}

struct MetricPill: View {
    let label: String
    let value: Double // 0.0 - 1.0 (used to derive qualitative level)
    let color: Color

    private var qualitativeLevel: String {
        switch value {
        case ..<0.4:    return String(localized: "metric.level.low", defaultValue: "Niedrig")
        case 0.4..<0.65: return String(localized: "metric.level.medium", defaultValue: "Mittel")
        case 0.65..<0.85: return String(localized: "metric.level.high", defaultValue: "Hoch")
        default:        return String(localized: "metric.level.peak", defaultValue: "Peak")
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            Text(qualitativeLevel)
                .font(.callout.weight(.bold))
                .foregroundStyle(color)
                .frame(height: 44)

            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(AppDesign.Palette.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .shadow(color: .black.opacity(0.03), radius: 5, x: 0, y: 2)
    }
}

// MARK: - NEW: Cycle Blueprint (Strategic Overview)
struct CycleBlueprintView: View {
    let phases: [InsightsViewModel.PhaseStructure]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "insight.blueprint.title", defaultValue: "Zyklus-Strategie"))
                .font(.headline)
                .padding(.leading, 4)
            
            HStack(spacing: 8) {
                ForEach(phases) { phase in
                    VStack(spacing: 8) {
                        Text(phase.phase.localizedName.prefix(1)) // M, F, O, L
                            .font(.headline)
                            .foregroundStyle(phase.isCurrent ? .white : .secondary)
                            .frame(width: 36, height: 36)
                            .background(
                                Circle()
                                    .fill(phase.isCurrent ? phase.phase.accentColor : Color.secondary.opacity(0.1))
                            )
                        
                        Text(phase.focusLabel)
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(phase.isCurrent ? .primary : .secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(phase.isCurrent ? phase.phase.accentColor.opacity(0.1) : .clear)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(phase.isCurrent ? phase.phase.accentColor.opacity(0.3) : .clear, lineWidth: 1)
                    )
                }
            }
            .padding(8)
            .background(AppDesign.Palette.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
            .shadow(color: .black.opacity(0.03), radius: 5, x: 0, y: 2)
        }
    }
}

// MARK: - C) Cycle Intelligence
struct CycleIntelligenceView: View {
    let events: [InsightsViewModel.CycleEvent]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Text(String(localized: "insight.events.title", defaultValue: "Zyklus Intelligence"))
                    .font(.headline)
                Text(String(localized: "insight.events.forecast.badge", defaultValue: "Prognose"))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.secondary.opacity(0.12), in: Capsule())
            }
            .padding(.leading, 4)
            
            VStack(spacing: 12) {
                ForEach(events) { event in
                    HStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(eventColor(for: event.type).opacity(0.15))
                                .frame(width: 44, height: 44)
                            
                            Image(systemName: eventIcon(for: event.type))
                                .foregroundStyle(eventColor(for: event.type))
                                .font(.system(size: 18, weight: .semibold))
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(event.title)
                                    .font(.subheadline.weight(.semibold))
                                
                                // Enhanced Visual Power Window
                                if event.isPowerWindow {
                                    Image(systemName: "bolt.fill")
                                        .font(.caption2)
                                        .foregroundStyle(.orange)
                                }
                            }
                            
                            Text(eventDescription(for: event.type))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        Spacer()
                        
                        Text(event.dateLabel)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(event.isPowerWindow ? .orange : .secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(
                                event.isPowerWindow ? Color.orange.opacity(0.15) : Color.secondary.opacity(0.1),
                                in: Capsule()
                            )
                    }
                    .padding(12)
                    .background(
                        event.isPowerWindow ? Color.orange.opacity(0.05) : AppDesign.Palette.cardBackground
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(event.isPowerWindow ? Color.orange.opacity(0.3) : .clear, lineWidth: 1)
                    )
                }
            }
        }
    }
    
    private func eventColor(for type: InsightsViewModel.CycleEvent.EventType) -> Color {
        switch type {
        case .period: return .red
        case .ovulation: return .purple
        case .powerWindow: return .orange
        }
    }
    
    private func eventIcon(for type: InsightsViewModel.CycleEvent.EventType) -> String {
        switch type {
        case .period: return "drop.fill"
        case .ovulation: return "star.fill"
        case .powerWindow: return "bolt.fill"
        }
    }
    
    private func eventDescription(for type: InsightsViewModel.CycleEvent.EventType) -> String {
        switch type {
        case .period:
            return String(localized: "insight.event.desc.period", defaultValue: "Neuer Zyklus beginnt")
        case .ovulation:
            return String(localized: "insight.event.desc.ovulation", defaultValue: "Hormoneller Höhepunkt")
        case .powerWindow:
            return String(localized: "insight.event.desc.power", defaultValue: "Beste Zeit für PRs")
        }
    }
}

// MARK: - D) Recommendation Card
struct RecommendationCard: View {
    let rec: InsightsViewModel.Recommendation
    let phase: CyclePhase
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "insight.rec.title", defaultValue: "Coach Tipp"))
                .font(.headline)
                .padding(.leading, 4)
            
            HStack(spacing: 0) {
                Rectangle()
                    .fill(phase.accentColor)
                    .frame(width: 6)
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: rec.icon)
                            .foregroundStyle(phase.accentColor)
                        Text(rec.title)
                            .font(.headline)
                    }
                    
                    Text(rec.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
            }
            .background(AppDesign.Palette.cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: .black.opacity(0.03), radius: 5, x: 0, y: 2)
        }
    }
}

// MARK: - Feedback Accuracy Section

struct FeedbackAccuracySection: View {
    let accuracies: [InsightsViewModel.FeedbackAccuracy]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "insights.feedback.title", defaultValue: "Empfehlungs-Trefferquote"))
                .font(.title3.weight(.semibold))
            Text(String(localized: "insights.feedback.subtitle", defaultValue: "Wie oft hat die Trainingsempfehlung zu dir gepasst"))
                .font(.caption)
                .foregroundStyle(.secondary)

            ForEach(accuracies) { accuracy in
                HStack(spacing: 12) {
                    Circle()
                        .fill(accuracy.phase.accentColor)
                        .frame(width: 10, height: 10)
                    Text(accuracy.phase.localizedName)
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Text(String(format: "%.0f%%", accuracy.accuracy * 100))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(accuracy.accuracy >= 0.7 ? .green : accuracy.accuracy >= 0.5 ? .orange : .red)
                    Text(String(localized: "insights.feedback.basedOn", defaultValue: "von \(accuracy.totalFeedbacks)"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// Preview Provider
#Preview {
    InsightsScreen(
        settings: CycleSettings(),
        records: []
    )
}
