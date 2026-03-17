import Charts
import SwiftUI
import SwiftData

struct InsightsScreen: View {
    let settings: CycleSettings
    let records: [CycleRecord]

    @Query(sort: \WorkoutEntry.date, order: .reverse) private var workouts: [WorkoutEntry]
    @Query(sort: \WeightEntry.date, order: .reverse) private var weights: [WeightEntry]
    @State private var viewModel = InsightsViewModel()
    @State private var selectedPhaseDetail: InsightsViewModel.WorkoutPhaseDetail?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(String(localized: "insights.title"))
                        .font(.system(size: 34, weight: .bold, design: .rounded))

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        ForEach(viewModel.stats) { stat in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(stat.title)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.secondary)
                                Text(stat.value)
                                    .font(.title3.weight(.bold))
                                    .lineLimit(3)
                                    .minimumScaleFactor(0.8)
                            }
                            .frame(maxWidth: .infinity, minHeight: 110, alignment: .leading)
                            .padding(18)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                        }
                    }

                    energyCurveSection
                    personalRecordSection
                    workoutCorrelationSection
                    weightNormalizationSection
                    cycleHistorySection
                    VStack(alignment: .leading, spacing: 14) {
                        Text(String(localized: "insights.nextWindow"))
                            .font(.headline)

                        ForEach(viewModel.upcomingDays) { day in
                            HStack(spacing: 14) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(day.date, format: .dateTime.weekday(.abbreviated).day())
                                        .font(.headline)
                                    Text(day.phase.localizedName)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }

                                Spacer()

                                VStack(alignment: .trailing, spacing: 4) {
                                    Text("\(day.energyScore)%")
                                        .font(.headline.weight(.semibold))
                                    Text(String(localized: "today.energy"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                VStack(alignment: .trailing, spacing: 4) {
                                    Text("\(day.strengthScore)%")
                                        .font(.headline.weight(.semibold))
                                    Text(String(localized: "today.strength"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(16)
                            .background(day.phase.secondaryColor.opacity(0.7), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle(String(localized: "tab.insights"))
            .navigationBarTitleDisplayMode(.inline)
        }
        .task(id: refreshKey) {
            viewModel.update(settings: settings, records: records, workouts: workouts, weights: weights)
        }
        .sheet(item: $selectedPhaseDetail) { detail in
            WorkoutPhaseDetailSheet(detail: detail)
        }
    }

    private var energyCurveSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "insights.energyCurve"))
                .font(.headline)

            Chart {
                ForEach(viewModel.energyCurve) { point in
                    AreaMark(
                        x: .value("Date", point.date),
                        y: .value("Energy", point.energyScore)
                    )
                    .foregroundStyle(point.phase.accentColor.opacity(0.15))

                    LineMark(
                        x: .value("Date", point.date),
                        y: .value("Energy", point.energyScore)
                    )
                    .foregroundStyle(point.phase.accentColor)
                    .interpolationMethod(.catmullRom)

                    PointMark(
                        x: .value("Date", point.date),
                        y: .value("Energy", point.energyScore)
                    )
                    .foregroundStyle(point.phase.accentColor)
                }
            }
            .frame(height: 220)
            .chartYScale(domain: 0...100)
            .chartXAxis {
                AxisMarks(values: .stride(by: .day, count: 7)) { value in
                    AxisGridLine()
                    AxisTick()
                    AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading)
            }
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var workoutCorrelationSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(String(localized: "insights.workoutPhaseCorrelation"))
                    .font(.headline)
                Spacer()
                if let strongestWorkoutPhase = viewModel.strongestWorkoutPhase {
                    PhaseBadge(phase: strongestWorkoutPhase)
                }
            }

            if workouts.isEmpty {
                Text(String(localized: "insights.workoutEmpty"))
                    .foregroundStyle(.secondary)
            } else {
                Chart(viewModel.workoutByPhase) { point in
                    BarMark(
                        x: .value("Phase", point.phase.localizedName),
                        y: .value("Workouts", point.workouts)
                    )
                    .foregroundStyle(point.phase.accentColor)
                    .annotation(position: .top) {
                        if point.workouts > 0 {
                            Text("\(point.workouts)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .frame(height: 220)

                if !viewModel.workoutInsights.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(viewModel.workoutInsights) { insight in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 10) {
                                    if let phase = insight.phase {
                                        PhaseBadge(phase: phase)
                                    }

                                    Text(insight.title)
                                        .font(.subheadline.weight(.semibold))
                                }

                                Text(insight.message)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        }
                    }
                }

                Text(String(localized: "insights.phaseDetail.tapHint"))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)

                ForEach(viewModel.workoutByPhase) { point in
                    Button {
                        selectedPhaseDetail = viewModel.phaseDetail(for: point.phase)
                    } label: {
                        workoutPhaseCard(point)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var personalRecordSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(String(localized: "insights.personalRecordsTitle"))
                    .font(.headline)
                Spacer()
                if let strongestPRPhase = viewModel.strongestPRPhase {
                    PhaseBadge(phase: strongestPRPhase)
                }
            }

            if viewModel.personalRecordByPhase.reduce(0, { $0 + $1.records }) == 0 {
                Text(String(localized: "insights.personalRecordsEmpty"))
                    .foregroundStyle(.secondary)
            } else {
                if let prediction = viewModel.personalRecordPrediction {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "insights.prPrediction.title"))
                            .font(.subheadline.weight(.semibold))
                        Text(prediction.summary)
                            .font(.subheadline.weight(.medium))
                        Text(prediction.rationale)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 10) {
                            PhaseBadge(phase: prediction.targetPhase)
                            Text(prediction.targetDate, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }

                Chart(viewModel.personalRecordByPhase) { point in
                    BarMark(
                        x: .value("Phase", point.phase.localizedName),
                        y: .value("PRs", point.records)
                    )
                    .foregroundStyle(point.phase.accentColor)
                    .annotation(position: .top) {
                        if point.records > 0 {
                            Text("\(point.records)")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .frame(height: 210)

                if viewModel.personalRecordHighlights.isEmpty == false {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "insights.prHistory.title"))
                            .font(.subheadline.weight(.semibold))

                        ForEach(viewModel.personalRecordHighlights) { highlight in
                            PersonalRecordHistoryCard(highlight: highlight)
                        }
                    }
                }
            }
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var cycleHistorySection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "insights.cycleHistory"))
                .font(.headline)

            if viewModel.cycleHistory.isEmpty {
                Text(String(localized: "insights.cycleHistoryEmpty"))
                    .foregroundStyle(.secondary)
            } else {
                Chart(viewModel.cycleHistory) { point in
                    BarMark(
                        x: .value("Cycle", point.label),
                        y: .value("Length", point.length)
                    )
                    .foregroundStyle(CyclePhase.luteal.accentColor)
                    .annotation(position: .top) {
                        Text("\(point.length)")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(height: 220)
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
            }
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var weightNormalizationSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "insights.weight.title"))
                .font(.headline)

            if viewModel.weightTrend.isEmpty {
                Text(String(localized: "insights.weight.empty"))
                    .foregroundStyle(.secondary)
            } else {
                if let weightSummary = viewModel.weightSummary {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        WorkoutMetricChip(
                            title: String(localized: "insights.weight.latest"),
                            value: weightLabel(weightSummary.latestRawWeightKg)
                        )

                        WorkoutMetricChip(
                            title: String(localized: "insights.weight.normalized"),
                            value: weightLabel(weightSummary.latestNormalizedWeightKg)
                        )

                        WorkoutMetricChip(
                            title: String(localized: "insights.weight.phase"),
                            value: weightSummary.latestPhase.localizedName
                        )
                    }
                }

                Chart {
                    ForEach(viewModel.weightTrend) { point in
                        LineMark(
                            x: .value("Date", point.date),
                            y: .value("Raw", point.rawWeightKg)
                        )
                        .foregroundStyle(point.phase.accentColor)
                        .interpolationMethod(.catmullRom)

                        LineMark(
                            x: .value("Date", point.date),
                            y: .value("Normalized", point.normalizedWeightKg)
                        )
                        .foregroundStyle(.secondary)
                        .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 4]))
                        .interpolationMethod(.catmullRom)
                    }
                }
                .frame(height: 220)
                .chartYAxis {
                    AxisMarks(position: .leading)
                }

                Text(String(localized: "insights.weight.legend"))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)

                if viewModel.weightInsights.isEmpty == false {
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(viewModel.weightInsights) { insight in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(insight.title)
                                    .font(.subheadline.weight(.semibold))
                                Text(insight.message)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        }
                    }
                }
            }
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var refreshKey: String {
        [
            settings.calculationModeRaw,
            settings.lastPeriodStartDate.ISO8601Format(),
            "\(settings.manualCycleLength ?? 0)",
            "\(settings.manualPeriodDuration ?? 0)",
            "\(records.count)",
            "\(workouts.count)",
            "\(weights.count)",
            workouts.map {
                "\($0.id.uuidString)-\($0.updatedAt.timeIntervalSince1970)-\($0.isPersonalRecord ? 1 : 0)"
            }.joined(separator: ","),
            weights.map {
                "\($0.id.uuidString)-\($0.updatedAt.timeIntervalSince1970)"
            }.joined(separator: ","),
        ].joined(separator: "-")
    }

    private func weightLabel(_ value: Double) -> String {
        String(format: String(localized: "insights.weight.kgFormat"), locale: .current, value)
    }

    private func workoutPhaseCard(_ point: InsightsViewModel.WorkoutPhasePoint) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 10) {
                    Circle()
                        .fill(point.phase.accentColor)
                        .frame(width: 10, height: 10)
                    Text(point.phase.localizedName)
                }

                Spacer()

                Text("\(point.workouts)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                WorkoutMetricChip(
                    title: String(localized: "insights.workoutMetricDuration"),
                    value: String(
                        format: String(localized: "insights.workoutAvgDuration"),
                        locale: .current,
                        point.averageDurationMinutes
                    )
                )

                WorkoutMetricChip(
                    title: String(localized: "insights.workoutMetricPRs"),
                    value: String(
                        format: String(localized: "insights.prHistory.count"),
                        locale: .current,
                        point.personalRecords
                    )
                )

                WorkoutMetricChip(
                    title: String(localized: "insights.workoutMetricPeakSessions"),
                    value: String(
                        format: String(localized: "insights.workoutTopSessions"),
                        locale: .current,
                        point.topSessions
                    )
                )

                if let averageEnergyKcal = point.averageEnergyKcal {
                    WorkoutMetricChip(
                        title: String(localized: "insights.workoutMetricEnergy"),
                        value: String(
                            format: String(localized: "insights.workoutAvgEnergy"),
                            locale: .current,
                            averageEnergyKcal
                        )
                    )
                }

                if let averageHeartRate = point.averageHeartRate {
                    WorkoutMetricChip(
                        title: String(localized: "insights.workoutMetricHeartRate"),
                        value: String(
                            format: String(localized: "insights.workoutAvgHeartRate"),
                            locale: .current,
                            averageHeartRate
                        )
                    )
                }

                if let averageExertion = point.averageExertion {
                    WorkoutMetricChip(
                        title: String(localized: "insights.workoutMetricExertion"),
                        value: String(
                            format: String(localized: "insights.workoutAvgExertion"),
                            locale: .current,
                            averageExertion
                        )
                    )
                }
            }
        }
        .font(.footnote.weight(.medium))
        .padding(16)
        .background(point.phase.secondaryColor.opacity(0.55), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct WorkoutMetricChip: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct PersonalRecordHistoryCard: View {
    let highlight: InsightsViewModel.PersonalRecordExercise

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(highlight.name)
                        .font(.subheadline.weight(.semibold))
                    Text(
                        String(
                            format: String(localized: "insights.prHistory.count"),
                            locale: .current,
                            highlight.records
                        )
                    )
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                }

                Spacer()

                PhaseBadge(phase: highlight.latestPhase)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "insights.prHistory.lastPR"))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                Text(highlight.latestDate, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.subheadline)
            }

            if let bestLiftSummary = highlight.bestLiftSummary {
                VStack(alignment: .leading, spacing: 6) {
                    Text(String(localized: "insights.prHistory.bestLift"))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    Text(bestLiftSummary)
                        .font(.subheadline)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct WorkoutPhaseDetailSheet: View {
    @Environment(\.dismiss) private var dismiss

    let detail: InsightsViewModel.WorkoutPhaseDetail

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            PhaseBadge(phase: detail.phase)
                            Spacer()
                            Text(detail.rangeLabel)
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(detail.phase.accentColor)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(detail.phase.secondaryColor, in: Capsule())
                        }

                        Text(detail.phase.localizedName)
                            .font(.system(size: 30, weight: .bold, design: .rounded))

                        Text(detail.phase.heroSummary)
                            .font(.body.weight(.medium))
                            .foregroundStyle(.secondary)

                        Text(
                            String(
                                format: String(localized: "insights.phaseDetail.dataBasis"),
                                locale: .current,
                                detail.workouts
                            )
                        )
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                    }
                    .padding(20)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "insights.phaseDetail.phaseStats"))
                            .font(.headline)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            PhaseDetailMetricChip(
                                title: String(localized: "insights.phaseDetail.phaseDuration"),
                                value: String(
                                    format: String(localized: "insights.phaseDetail.daysValue"),
                                    locale: .current,
                                    detail.phaseDurationDays
                                )
                            )

                            PhaseDetailMetricChip(
                                title: String(localized: "today.energy"),
                                value: "\(detail.phase.energyScore)%"
                            )

                            PhaseDetailMetricChip(
                                title: String(localized: "today.strength"),
                                value: "\(detail.phase.strengthScore)%"
                            )

                            PhaseDetailMetricChip(
                                title: String(localized: "insights.phaseDetail.workoutShare"),
                                value: String(
                                    format: String(localized: "insights.phaseDetail.percentValue"),
                                    locale: .current,
                                    detail.workoutSharePercent
                                )
                            )

                            PhaseDetailMetricChip(
                                title: String(localized: "insights.workoutMetricPRs"),
                                value: String(
                                    format: String(localized: "insights.prHistory.count"),
                                    locale: .current,
                                    detail.personalRecords
                                )
                            )
                        }
                    }
                    .padding(20)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    if detail.workouts == 0 {
                        Text(String(localized: "insights.phaseDetail.noWorkouts"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding(20)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    } else {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(String(localized: "insights.phaseDetail.personalStats"))
                                .font(.headline)

                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                                if let averageDurationMinutes = detail.averageDurationMinutes {
                                    PhaseDetailMetricChip(
                                        title: String(localized: "insights.workoutMetricDuration"),
                                        value: String(
                                            format: String(localized: "insights.workoutAvgDuration"),
                                            locale: .current,
                                            averageDurationMinutes
                                        )
                                    )
                                }

                                PhaseDetailMetricChip(
                                    title: String(localized: "insights.workoutMetricPeakSessions"),
                                    value: String(
                                        format: String(localized: "insights.workoutTopSessions"),
                                        locale: .current,
                                        detail.topSessions
                                    )
                                )

                                if let averageEnergyKcal = detail.averageEnergyKcal {
                                    PhaseDetailMetricChip(
                                        title: String(localized: "insights.workoutMetricEnergy"),
                                        value: String(
                                            format: String(localized: "insights.workoutAvgEnergy"),
                                            locale: .current,
                                            averageEnergyKcal
                                        )
                                    )
                                }

                                if let averageHeartRate = detail.averageHeartRate {
                                    PhaseDetailMetricChip(
                                        title: String(localized: "insights.workoutMetricHeartRate"),
                                        value: String(
                                            format: String(localized: "insights.workoutAvgHeartRate"),
                                            locale: .current,
                                            averageHeartRate
                                        )
                                    )
                                }

                                if let averageExertion = detail.averageExertion {
                                    PhaseDetailMetricChip(
                                        title: String(localized: "insights.workoutMetricExertion"),
                                        value: String(
                                            format: String(localized: "insights.workoutAvgExertion"),
                                            locale: .current,
                                            averageExertion
                                        )
                                    )
                                }

                                if let longestSessionMinutes = detail.longestSessionMinutes {
                                    PhaseDetailMetricChip(
                                        title: String(localized: "insights.phaseDetail.longestSession"),
                                        value: String(
                                            format: String(localized: "insights.workoutAvgDuration"),
                                            locale: .current,
                                            longestSessionMinutes
                                        )
                                    )
                                }

                                if let mostCommonWorkoutType = detail.mostCommonWorkoutType {
                                    PhaseDetailMetricChip(
                                        title: String(localized: "insights.phaseDetail.mostCommonWorkout"),
                                        value: mostCommonWorkoutType
                                    )
                                }
                            }
                        }
                        .padding(20)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                        if detail.relatedInsights.isEmpty == false {
                            VStack(alignment: .leading, spacing: 12) {
                                Text(String(localized: "insights.phaseDetail.patterns"))
                                    .font(.headline)

                                ForEach(detail.relatedInsights) { insight in
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text(insight.title)
                                            .font(.subheadline.weight(.semibold))
                                        Text(insight.message)
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(16)
                                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                                }
                            }
                            .padding(20)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                        }

                        if detail.durationDeltaPercent != nil || detail.energyDeltaPercent != nil || detail.heartRateDelta != nil {
                            VStack(alignment: .leading, spacing: 12) {
                                Text(String(localized: "insights.phaseDetail.comparison"))
                                    .font(.headline)

                                if let durationDeltaPercent = detail.durationDeltaPercent {
                                    PhaseDetailRow(
                                        title: String(localized: "insights.workoutMetricDuration"),
                                        value: deltaPercentLabel(durationDeltaPercent)
                                    )
                                }

                                if let energyDeltaPercent = detail.energyDeltaPercent {
                                    PhaseDetailRow(
                                        title: String(localized: "insights.workoutMetricEnergy"),
                                        value: deltaPercentLabel(energyDeltaPercent)
                                    )
                                }

                                if let heartRateDelta = detail.heartRateDelta {
                                    PhaseDetailRow(
                                        title: String(localized: "insights.workoutMetricHeartRate"),
                                        value: deltaHeartRateLabel(heartRateDelta)
                                    )
                                }

                                if let exertionDelta = detail.exertionDelta {
                                    PhaseDetailRow(
                                        title: String(localized: "insights.workoutMetricExertion"),
                                        value: deltaExertionLabel(exertionDelta)
                                    )
                                }
                            }
                            .padding(20)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                        }
                    }

                    PhaseDetailTextCard(
                        title: String(localized: "today.phaseDetail.bodyImpact"),
                        text: detail.phase.bodyImpact
                    )

                    PhaseDetailTextCard(
                        title: String(localized: "today.phaseDetail.trainingFocus"),
                        text: detail.phase.trainingFocus
                    )

                    PhaseDetailTextCard(
                        title: String(localized: "today.gymTip"),
                        text: detail.phase.gymTip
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

    private func deltaPercentLabel(_ value: Double) -> String {
        String(format: "%+.0f%%", locale: .current, value)
    }

    private func deltaHeartRateLabel(_ value: Double) -> String {
        String(format: "%+.0f BPM", locale: .current, value)
    }

    private func deltaExertionLabel(_ value: Double) -> String {
        String(format: "%+.1f RPE", locale: .current, value)
    }
}

private struct PhaseDetailMetricChip: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct PhaseDetailTextCard: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
            Text(text)
                .font(.subheadline)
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
