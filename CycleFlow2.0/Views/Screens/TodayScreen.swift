import SwiftUI

struct TodayScreen: View {
    let settings: CycleSettings
    let records: [CycleRecord]
    let entries: [CycleEntry]
    let healthKitManager: HealthKitManager
    let onLogPeriod: () -> Void
    let onLogWorkout: () -> Void
    let onLogWeight: () -> Void

    @State private var viewModel = TodayViewModel()
    @State private var selectedPhase: CyclePhase?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    PhaseHeroCard(
                        phase: viewModel.currentPhase,
                        cycleDay: viewModel.cycleDay,
                        summary: viewModel.currentPhase.heroSummary
                    )
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(
                        "\(viewModel.currentPhase.localizedName), \(String(localized: "today.hero.accessibility")) \(viewModel.cycleDay)"
                    )

                    ForEach(settings.visibleTodaySections) { section in
                        todaySectionView(section)
                    }

                    actionButtons
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .task(id: refreshKey) {
            await viewModel.update(
                settings: settings,
                records: records,
                entries: entries,
                healthKitManager: healthKitManager
            )
        }
        .sheet(item: $selectedPhase) { phase in
            PhaseDetailSheet(
                phase: phase,
                rangeLabel: phaseRangeLabel(for: phase),
                isCurrentPhase: phase == viewModel.currentPhase
            )
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "today.title"))
                .font(.system(size: 36, weight: .bold, design: .rounded))
            Text(String(localized: "today.subtitle"))
                .font(.body.weight(.medium))
                .foregroundStyle(.secondary)
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Button(action: onLogWorkout) {
                    HStack {
                        Image(systemName: "dumbbell.fill")
                        Text(String(localized: "today.logWorkoutButton"))
                            .fontWeight(.semibold)
                    }
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .stroke(viewModel.currentPhase.accentColor.opacity(0.28), lineWidth: 1)
                    }
                }
                .accessibilityLabel(String(localized: "today.logWorkoutButton"))

                Button(action: onLogPeriod) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text(String(localized: "today.logButton"))
                            .fontWeight(.semibold)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(viewModel.currentPhase.accentColor, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
                .accessibilityLabel(String(localized: "today.logButton"))
            }

            Button(action: onLogWeight) {
                HStack {
                    Image(systemName: "scalemass.fill")
                    Text(String(localized: "today.logWeightButton"))
                        .fontWeight(.semibold)
                }
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(viewModel.currentPhase.secondaryColor.opacity(0.35), lineWidth: 1)
                }
            }
            .accessibilityLabel(String(localized: "today.logWeightButton"))
        }
        .padding(.top, 4)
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
            CycleTimelineCard(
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
        }
    }

    private var metricsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "today.readiness.title"))
                .font(.title3.weight(.semibold))

            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(String(localized: "today.readiness.scoreLabel"))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                        Text("\(viewModel.readinessState.score)")
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                    }

                    Spacer()

                    Text(viewModel.readinessState.title)
                        .font(.headline.weight(.semibold))
                        .multilineTextAlignment(.trailing)
                }

                Text(viewModel.readinessState.summary)
                    .foregroundStyle(.secondary)

                CoachingInfoRow(
                    title: String(localized: "today.readiness.actionLabel"),
                    message: viewModel.readinessState.action
                )

                Text(viewModel.readinessState.dataStatus)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(viewModel.readinessState.factors) { factor in
                        ReadinessFactorChip(factor: factor)
                    }
                }
            }
            .padding(18)
            .background(readinessBackground, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

            Text(String(localized: "today.coaching.title"))
                .font(.title3.weight(.semibold))

            VStack(alignment: .leading, spacing: 12) {
                Text(viewModel.trainingGuidance.title)
                    .font(.title3.weight(.bold))

                Text(viewModel.trainingGuidance.summary)
                    .foregroundStyle(.secondary)

                CoachingInfoRow(
                    title: String(localized: "today.coaching.recommended"),
                    message: viewModel.trainingGuidance.recommendedSession
                )

                CoachingInfoRow(
                    title: String(localized: "today.coaching.watchout"),
                    message: viewModel.trainingGuidance.watchout
                )

                Text(viewModel.trainingGuidance.confidenceNote)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
            }
            .padding(18)
            .background(viewModel.currentPhase.secondaryColor.opacity(0.72), in: RoundedRectangle(cornerRadius: 24, style: .continuous))

            VStack(alignment: .leading, spacing: 12) {
                Text(String(localized: "today.coaching.profileNote"))
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)

                MetricBar(
                    title: String(localized: "today.coaching.energyProfile"),
                    value: viewModel.currentPhase.energyScore,
                    accentColor: viewModel.currentPhase.accentColor
                )
                MetricBar(
                    title: String(localized: "today.coaching.strengthProfile"),
                    value: viewModel.currentPhase.strengthScore,
                    accentColor: viewModel.currentPhase.secondaryColor
                )
            }

            Text(String(localized: "today.nutrition.title"))
                .font(.title3.weight(.semibold))

            VStack(alignment: .leading, spacing: 12) {
                Text(viewModel.nutritionGuidance.summary)
                    .foregroundStyle(.secondary)

                CoachingInfoRow(
                    title: String(localized: "today.nutrition.foodLabel"),
                    message: viewModel.nutritionGuidance.nutritionFocus
                )

                CoachingInfoRow(
                    title: String(localized: "today.nutrition.supplementLabel"),
                    message: viewModel.nutritionGuidance.supplementHint
                )

                CoachingInfoRow(
                    title: String(localized: "today.nutrition.watchoutLabel"),
                    message: viewModel.nutritionGuidance.watchout
                )

                Text(viewModel.nutritionGuidance.disclaimer)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .padding(18)
            .background(viewModel.currentPhase.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    private var readinessBackground: Color {
        switch viewModel.readinessState.band {
        case .high:
            CyclePhase.follicular.secondaryColor.opacity(0.82)
        case .medium:
            CyclePhase.luteal.secondaryColor.opacity(0.82)
        case .low:
            CyclePhase.menstruation.secondaryColor.opacity(0.82)
        }
    }

    private var phaseOverviewSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "today.phases.title"))
                .font(.title3.weight(.semibold))

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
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
                    .buttonStyle(.plain)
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
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "today.recentEntries"))
                .font(.title3.weight(.semibold))

            if viewModel.recentEntries.isEmpty {
                Text(String(localized: "today.noEntries"))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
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
                    .padding(18)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
            }
        }
    }

    private var refreshKey: String {
        [
            settings.calculationModeRaw,
            settings.todaySectionOrderRaw.joined(separator: ","),
            settings.hiddenTodaySectionIDsRaw.joined(separator: ","),
            settings.lastPeriodStartDate.ISO8601Format(),
            "\(settings.manualCycleLength ?? 0)",
            "\(settings.manualPeriodDuration ?? 0)",
            "\(settings.healthKitSyncEnabled)",
            "\(records.count)",
            "\(entries.count)",
        ].joined(separator: "-")
    }
}

private struct CoachingInfoRow: View {
    let title: String
    let message: String

    var bodyContent: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.bold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            Text(message)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)
        }
    }

    var body: some View {
        bodyContent
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(.white.opacity(0.34), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct ReadinessFactorChip: View {
    let factor: TodayReadinessFactor

    private var tint: Color {
        switch factor.impact {
        case .positive:
            .green
        case .neutral:
            .orange
        case .caution:
            .red
        case .unavailable:
            .secondary
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(factor.title)
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                Circle()
                    .fill(tint)
                    .frame(width: 8, height: 8)
                Text(factor.value)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.white.opacity(0.28), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct CycleTimelineCard: View {
    let cycleDay: Int
    let cycleLength: Int
    let periodDuration: Int

    private var ovulationDay: Int {
        max(1, cycleLength - 14)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "today.timeline.title"))
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)
                .tracking(0.6)
                .textCase(.uppercase)

            GeometryReader { proxy in
                let segmentCount = max(cycleLength, 1)
                let spacing = CGFloat(3)
                let totalSpacing = spacing * CGFloat(max(segmentCount - 1, 0))
                let segmentWidth = max(4, (proxy.size.width - totalSpacing) / CGFloat(segmentCount))

                HStack(spacing: spacing) {
                    ForEach(1...segmentCount, id: \.self) { day in
                        RoundedRectangle(cornerRadius: min(segmentWidth / 2, 6), style: .continuous)
                            .fill(color(for: day))
                            .frame(width: segmentWidth, height: 18)
                            .overlay {
                                if day == cycleDay {
                                    RoundedRectangle(cornerRadius: min(segmentWidth / 2, 6), style: .continuous)
                                        .stroke(.black.opacity(0.7), lineWidth: 1.25)
                                        .overlay {
                                            HStack(spacing: 2) {
                                                Capsule()
                                                    .fill(.white)
                                                    .frame(width: 2.5, height: 10)
                                                Capsule()
                                                    .fill(.white)
                                                    .frame(width: 2.5, height: 10)
                                            }
                                        }
                                }
                            }
                    }
                }
            }
            .frame(height: 18)

            HStack(alignment: .firstTextBaseline) {
                Text(String(format: String(localized: "today.timeline.start"), locale: .current, 1))
                Spacer()
                Text(String(format: String(localized: "today.timeline.ovulation"), locale: .current, ovulationDay))
                    .multilineTextAlignment(.center)
                Spacer()
                Text(String(format: String(localized: "today.timeline.end"), locale: .current, cycleLength))
                    .multilineTextAlignment(.trailing)
            }
            .font(.system(size: 12, weight: .medium, design: .rounded))
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(Color.white.opacity(0.88))
        )
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color.black.opacity(0.04), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 3)
    }

    private func color(for day: Int) -> Color {
        switch day {
        case 1...periodDuration:
            return Color(red: 0.84, green: 0.32, blue: 0.50)
        case ovulationDay...(ovulationDay + 3):
            return Color(red: 0.80, green: 0.53, blue: 0.12)
        case let value where value < ovulationDay:
            return Color(red: 0.39, green: 0.62, blue: 0.14)
        default:
            return Color(red: 0.24, green: 0.55, blue: 0.89)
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
                tint: phase.accentColor
            )

            MiniMetricRow(
                title: String(localized: "today.strength"),
                value: phase.strengthScore,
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
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(value)%")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.primary)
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
                        PhaseDetailRow(title: String(localized: "today.energy"), value: "\(phase.energyScore)%")
                        PhaseDetailRow(title: String(localized: "today.strength"), value: "\(phase.strengthScore)%")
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
