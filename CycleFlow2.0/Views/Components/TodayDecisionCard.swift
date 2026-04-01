import SwiftUI

struct TodayDecisionCard: View {
    let decision: TodayViewModel.DailyDecision
    let phase: CyclePhase

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 14) {
                ZStack {
                    Circle()
                        .fill(tint.opacity(0.14))
                        .frame(width: 52, height: 52)

                    Image(systemName: symbolName)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(tint)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text(String(localized: "today.decision.eyebrow", defaultValue: "Heute sinnvoll"))
                        .font(.caption.weight(.bold))
                        .tracking(0.9)
                        .textCase(.uppercase)
                        .foregroundStyle(tint)

                    Text(decision.kind.localizedTitle)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)

                    Text(decision.headline)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 12)

                VStack(alignment: .trailing, spacing: 5) {
                    Text(decision.sourceLabel)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(tint)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(tint.opacity(0.12), in: Capsule())

                    Label(decision.trainingGoal.localizedName, systemImage: decision.trainingGoal.icon)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(tint.opacity(0.75))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(tint.opacity(0.08), in: Capsule())
                }
                .accessibilityHidden(true)
            }

            Text(decision.explanation)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if decision.supportingSignals.isEmpty == false {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(decision.supportingSignals) { signal in
                            HStack(spacing: 8) {
                                Image(systemName: signal.icon)
                                    .font(.caption.weight(.bold))
                                Text(signal.text)
                                    .font(.caption.weight(.semibold))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color.primary.opacity(0.07), in: Capsule())
                        }
                    }
                }
            }

            workoutSuggestionSection

            Label(decision.kind.primaryActionHint, systemImage: symbolName)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(tint.opacity(0.1), in: Capsule())

            trustFooterLine
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(backgroundOverlay)
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(tint.opacity(0.18), lineWidth: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    @ViewBuilder private var trustFooterLine: some View {
        if decision.cyclesCount > 0 {
            let cyclesText = decision.cyclesCount == 1
                ? String(localized: "today.decision.trust.cycle", defaultValue: "1 Zyklus")
                : String(
                    localized: "today.decision.trust.cycles",
                    defaultValue: "\(decision.cyclesCount) Zyklen"
                  )
            let needsMore = !decision.isPersonalized && decision.cyclesCount < 3
            let suffix = needsMore
                ? String(
                    localized: "today.decision.trust.needsMore",
                    defaultValue: " · noch \(3 - decision.cyclesCount) bis zur Personalisierung"
                  )
                : ""
            Label(
                String(
                    localized: "today.decision.trust.label",
                    defaultValue: "Basierend auf \(cyclesText)\(suffix)"
                ),
                systemImage: "chart.line.uptrend.xyaxis"
            )
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
    }

    private var workoutSuggestionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(
                String(localized: "today.decision.workout.label", defaultValue: "Workout-Vorschlag"),
                systemImage: "dumbbell.fill"
            )
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)

            Text(decision.kind.workoutSuggestion(for: phase, goal: decision.trainingGoal))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 14)
        .padding(.horizontal, 16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var tint: Color {
        switch decision.kind {
        case .push:
            return phase == .ovulation ? CyclePhase.ovulation.accentColor : phase.accentColor
        case .moderate:
            return phase.accentColor
        case .recovery:
            return phase == .menstruation ? CyclePhase.menstruation.accentColor : CyclePhase.luteal.accentColor
        }
    }

    private var symbolName: String {
        switch decision.kind {
        case .push:
            return "bolt.fill"
        case .moderate:
            return "equal.circle.fill"
        case .recovery:
            return "figure.mind.and.body"
        }
    }

    private var backgroundOverlay: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(.thinMaterial)

            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            tint.opacity(0.16),
                            phase.secondaryColor.opacity(0.24),
                            Color.primary.opacity(0.04)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .fill(tint.opacity(0.12))
                .frame(width: 180, height: 180)
                .blur(radius: 24)
                .offset(x: 56, y: -48)
        }
    }

    private var accessibilityLabel: String {
        let signals = decision.supportingSignals.map(\.text).joined(separator: ", ")

        return [
            String(localized: "today.decision.eyebrow", defaultValue: "Heute sinnvoll"),
            decision.kind.localizedTitle,
            decision.headline,
            decision.explanation,
            decision.kind.workoutSuggestion(for: phase, goal: decision.trainingGoal),
            decision.kind.primaryActionHint,
            signals
        ]
        .filter { $0.isEmpty == false }
        .joined(separator: ", ")
    }
}
