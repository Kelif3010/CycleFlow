import SwiftUI
import SwiftData

struct TrainingPlanSheet: View {
    @Environment(\.dismiss) private var dismiss

    let phase: CyclePhase
    let cycleDay: Int
    let dailyDecision: TodayViewModel.DailyDecision
    let checkin: MorningCheckinData?
    let settings: CycleSettings
    let records: [CycleRecord]

    @Query(sort: \WorkoutEntry.date, order: .reverse) private var workouts: [WorkoutEntry]
    @State private var showingWorkoutLog = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    trainingHero
                    intensityContextSection
                    workoutSuggestionSection
                    coachTipSection
                    whyNowSection
                    logCTASection
                    trustFooterView
                }
                .padding(AppDesign.Spacing.screenPadding)
                .padding(.bottom, 36)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle(String(localized: "training.plan.title", defaultValue: "Training planen"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingWorkoutLog) {
                WorkoutLogSheet(
                    settings: settings,
                    records: records,
                    workouts: workouts
                )
            }
        }
    }

    // MARK: - Hero

    private var trainingHero: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                ZStack {
                    Circle()
                        .fill(phase.secondaryColor.opacity(0.24))
                        .frame(width: 54, height: 54)
                    Image(systemName: kindSymbol)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(phase.accentColor)
                }

                Spacer()

                Text("\(phase.localizedName) · Tag \(cycleDay)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(phase.accentColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(phase.accentColor.opacity(0.10), in: Capsule())
            }

            VStack(alignment: .leading, spacing: 8) {
                Text(dailyDecision.kind.headline)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                Text(dailyDecision.kind.heroSummary)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if dailyDecision.isAdjustedByCheckin {
                Label(
                    String(localized: "training.plan.adjustedByCheckin", defaultValue: "Angepasst durch deinen Check-in von heute"),
                    systemImage: "checkmark.circle.fill"
                )
                .font(.caption.weight(.semibold))
                .foregroundStyle(phase.accentColor)
            }
        }
        .padding(24)
        .background(
            LinearGradient(
                colors: [
                    phase.accentColor.opacity(0.18),
                    phase.secondaryColor.opacity(0.70)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 30, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .strokeBorder(phase.accentColor.opacity(0.16), lineWidth: 1)
        }
    }

    // MARK: - Intensität

    private var intensityContextSection: some View {
        detailSection(
            title: String(localized: "training.plan.intensity.title", defaultValue: "Heutiger Kontext")
        ) {
            HStack(spacing: 12) {
                ForEach(kindLabels, id: \.label) { item in
                    HStack(spacing: 6) {
                        Image(systemName: item.icon)
                            .font(.system(size: 13, weight: .semibold))
                        Text(item.label)
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(item.isActive ? phase.accentColor : Color.secondary.opacity(0.4))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        item.isActive
                            ? phase.accentColor.opacity(0.10)
                            : AppDesign.Palette.cardBackground,
                        in: Capsule()
                    )
                    .overlay {
                        if item.isActive {
                            Capsule().strokeBorder(phase.accentColor.opacity(0.20), lineWidth: 1)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Workout-Vorschlag

    private var workoutSuggestionSection: some View {
        detailSection(
            title: String(localized: "training.plan.suggestion.title", defaultValue: "Passend für heute")
        ) {
            VStack(alignment: .leading, spacing: 14) {
                Text(dailyDecision.kind.workoutSuggestion(
                    for: phase,
                    goal: dailyDecision.trainingGoal
                ))
                .font(.subheadline)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    Image(systemName: "target")
                        .font(.caption.weight(.semibold))
                    Text(dailyDecision.trainingGoal.localizedName)
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(.secondary)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(phase.accentColor.opacity(0.10), lineWidth: 1)
            }
        }
    }

    // MARK: - Coach-Tipp

    private var coachTipSection: some View {
        detailSection(
            title: String(localized: "training.plan.coach.title", defaultValue: "Im Training beachten")
        ) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "quote.bubble.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(phase.accentColor.opacity(0.6))
                    .padding(.top, 2)

                Text(dailyDecision.kind.coachTip)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Primäre Aktion

    private var whyNowSection: some View {
        detailSection(
            title: String(localized: "training.plan.primary.title", defaultValue: "Fokus heute")
        ) {
            HStack(alignment: .top, spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(phase.accentColor.opacity(0.12))
                        .frame(width: 44, height: 44)
                    Image(systemName: kindSymbol)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(phase.accentColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(dailyDecision.kind.primaryActionHint)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(dailyDecision.sourceLabel)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }
        }
    }

    // MARK: - CTA

    private var logCTASection: some View {
        Button {
            showingWorkoutLog = true
        } label: {
            Label(
                String(localized: "training.plan.log.cta", defaultValue: "Training loggen"),
                systemImage: "plus.circle.fill"
            )
            .font(.headline.weight(.semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(phase.accentColor, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(ScaleButtonStyle())
    }

    // MARK: - Trust Footer

    private var trustFooterView: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.shield")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 1)

            Text(
                String(
                    localized: "training.plan.trust",
                    defaultValue: "Dieser Hinweis basiert auf deiner Phase, deinem Trainingsziel und deinem Check-in. Er ist Kontext, kein Programm. Richte dich immer nach deinem Körpergefühl."
                )
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    // MARK: - Helpers

    private var kindSymbol: String {
        switch dailyDecision.kind {
        case .push:     return "bolt.fill"
        case .moderate: return "figure.walk"
        case .recovery: return "figure.mind.and.body"
        }
    }

    private struct KindLabel {
        let icon: String
        let label: String
        let isActive: Bool
    }

    private var kindLabels: [KindLabel] {
        [
            KindLabel(
                icon: "bolt.fill",
                label: String(localized: "today.decision.kind.push", defaultValue: "Intensiv"),
                isActive: dailyDecision.kind == .push
            ),
            KindLabel(
                icon: "figure.walk",
                label: String(localized: "today.decision.kind.moderate", defaultValue: "Moderat"),
                isActive: dailyDecision.kind == .moderate
            ),
            KindLabel(
                icon: "figure.mind.and.body",
                label: String(localized: "today.decision.kind.recovery", defaultValue: "Erholung"),
                isActive: dailyDecision.kind == .recovery
            ),
        ]
    }
}

// MARK: - Section Helper

@ViewBuilder
private func detailSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
    VStack(alignment: .leading, spacing: 12) {
        Text(title)
            .font(.headline.weight(.semibold))
        content()
    }
}
