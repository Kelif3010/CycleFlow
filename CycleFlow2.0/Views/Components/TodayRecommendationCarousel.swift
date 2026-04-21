import SwiftUI

struct TodayRecommendationCarousel: View {
    private enum ActiveSheet: String, Identifiable {
        case nutrition
        case recovery
        case training

        var id: String { rawValue }
    }

    let phase: CyclePhase
    let cycleDay: Int
    let nutritionRecommendation: TodayViewModel.NutritionRecommendation
    let recoveryDetailData: TodayViewModel.RecoveryDetailData
    let dailyDecision: TodayViewModel.DailyDecision?
    let healthContext: DailyHealthContext?
    let checkin: MorningCheckinData?
    let settings: CycleSettings
    let records: [CycleRecord]

    @State private var activeSheet: ActiveSheet?

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(String(localized: "today.recommendations.title", defaultValue: "Heute für dich"))
                    .font(.title3.weight(.semibold))

                Spacer()

                Text(phase.localizedName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(phase.accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(phase.accentColor.opacity(0.10), in: Capsule())
            }

            ScrollView(.horizontal, showsIndicators: false) {
                recommendationRow
                    .padding(.horizontal, 1)
            }
            .scrollClipDisabled()
        }
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .nutrition:
                NutritionRecommendationDetailSheet(
                    phase: phase,
                    cycleDay: cycleDay,
                    recommendation: nutritionRecommendation
                )
            case .recovery:
                RecoveryRecommendationDetailSheet(
                    phase: phase,
                    cycleDay: cycleDay,
                    dailyDecision: dailyDecision,
                    recoveryDetailData: recoveryDetailData,
                    healthContext: healthContext,
                    checkin: checkin
                )
            case .training:
                if let decision = dailyDecision {
                    TrainingPlanSheet(
                        phase: phase,
                        cycleDay: cycleDay,
                        dailyDecision: decision,
                        checkin: checkin,
                        settings: settings,
                        records: records
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var recommendationRow: some View {
        if #available(iOS 26, *) {
            GlassEffectContainer(spacing: 14) {
                HStack(spacing: 14) {
                    nutritionCard
                    recoveryCard
                    if dailyDecision != nil {
                        trainingCard
                    }
                }
            }
        } else {
            HStack(spacing: 14) {
                nutritionCard
                recoveryCard
                if dailyDecision != nil {
                    trainingCard
                }
            }
        }
    }

    private var nutritionCard: some View {
        Button {
            activeSheet = .nutrition
        } label: {
            TodayRecommendationCard(
                eyebrow: String(localized: "today.recommendations.nutrition", defaultValue: "Ernährung"),
                title: nutritionRecommendation.tip.title,
                summary: nutritionSummary,
                accent: phase.accentColor,
                symbolName: "leaf.fill",
                auxiliaryText: nutritionFoodPreview
            )
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityHint(
            String(
                localized: "today.recommendations.nutrition.hint",
                defaultValue: "Tippe fuer phasenpassende Lebensmittel und Hintergruende."
            )
        )
    }

    private var recoveryCard: some View {
        Button {
            activeSheet = .recovery
        } label: {
            TodayRecommendationCard(
                eyebrow: String(localized: "today.recommendations.recovery", defaultValue: "Erholung & Energie"),
                title: recoveryTitle,
                summary: recoverySummary,
                accent: recoveryAccent,
                symbolName: recoverySymbolName,
                auxiliaryText: recoveryAuxiliaryText
            )
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityHint(
            String(
                localized: "today.recommendations.recovery.hint",
                defaultValue: "Tippe fuer die heutige Einordnung aus Phase, Check-in und vorhandenen Health-Daten."
            )
        )
    }

    @ViewBuilder
    private var trainingCard: some View {
        if let decision = dailyDecision {
            Button {
                activeSheet = .training
            } label: {
                TodayRecommendationCard(
                    eyebrow: String(localized: "today.recommendations.training", defaultValue: "Training"),
                    title: decision.kind.headline,
                    summary: decision.kind.workoutSuggestion(for: phase, goal: decision.trainingGoal),
                    accent: phase.accentColor,
                    symbolName: trainingSymbol(for: decision.kind),
                    auxiliaryText: decision.sourceLabel
                )
            }
            .buttonStyle(ScaleButtonStyle())
            .accessibilityHint(
                String(
                    localized: "today.recommendations.training.hint",
                    defaultValue: "Tippe fuer phasen- und zielgenaue Trainingshinweise fuer heute."
                )
            )
        }
    }

    private var nutritionSummary: String {
        nutritionRecommendation.context ?? nutritionRecommendation.tip.explanation
    }

    private var nutritionFoodPreview: String {
        let foods = nutritionRecommendation.tip.exampleFoods
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.isEmpty == false }

        return Array(foods.prefix(3)).joined(separator: " · ")
    }

    private var recoveryTitle: String {
        guard let dailyDecision else {
            return String(localized: "today.recommendations.recovery.defaultTitle", defaultValue: "Phasen-Kontext")
        }

        switch dailyDecision.kind {
        case .push:
            return String(localized: "today.recommendations.recovery.title.push", defaultValue: "Belastung wirkt heute stabil")
        case .moderate:
            return String(localized: "today.recommendations.recovery.title.moderate", defaultValue: "Belastung eher dosieren")
        case .recovery:
            return String(localized: "today.recommendations.recovery.title.recovery", defaultValue: "Erholung darf heute Vorrang haben")
        }
    }

    private var recoverySummary: String {
        if let healthContext {
            var fragments: [String] = []

            if let sleep = healthContext.sleepDurationHours {
                fragments.append(
                    String(
                        format: String(localized: "today.recommendations.sleep.hours", defaultValue: "%.1f h Schlaf"),
                        locale: .current,
                        sleep
                    )
                )
            }

            if let hrv = healthContext.heartRateVariability {
                fragments.append(
                    String(
                        format: String(localized: "today.recommendations.hrv.value", defaultValue: "%.0f ms HRV"),
                        locale: .current,
                        hrv
                    )
                )
            }

            if fragments.isEmpty == false {
                return fragments.joined(separator: " · ")
            }
        }

        if let checkin {
            return String(
                format: String(
                    localized: "today.recommendations.checkin.summary",
                    defaultValue: "Check-in: Energie %d/5 · Bereitschaft %@"
                ),
                locale: .current,
                checkin.energyLevel,
                (checkin.readiness ?? .medium).localizedDescription
            )
        }

        return dailyDecision?.explanation
            ?? String(
                localized: "today.recommendations.recovery.fallback",
                defaultValue: "Ordnet deinen heutigen Kontext aus Phase und vorhandenen Signalen ein."
            )
    }

    private var recoveryAuxiliaryText: String {
        dailyDecision?.sourceLabel
            ?? String(localized: "today.recommendations.recovery.phaseBased", defaultValue: "Phasenbasiert")
    }

    private var recoverySymbolName: String {
        switch dailyDecision?.kind {
        case .push:
            return "bolt.heart.fill"
        case .moderate:
            return "waveform.path.ecg"
        case .recovery:
            return "figure.mind.and.body"
        case nil:
            return "moon.zzz.fill"
        }
    }

    private var recoveryAccent: Color {
        switch dailyDecision?.kind {
        case .push:
            return phase.accentColor
        case .moderate:
            return phase.accentColor.opacity(0.9)
        case .recovery:
            return phase == .menstruation ? CyclePhase.menstruation.accentColor : CyclePhase.luteal.accentColor
        case nil:
            return phase.accentColor
        }
    }

    private func trainingSymbol(for kind: TodayViewModel.DailyDecision.Kind) -> String {
        switch kind {
        case .push:     return "bolt.fill"
        case .moderate: return "figure.run"
        case .recovery: return "figure.mind.and.body"
        }
    }
}

private struct TodayRecommendationCard: View {
    let eyebrow: String
    let title: String
    let summary: String
    let accent: Color
    let symbolName: String
    let auxiliaryText: String

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                recommendationIcon

                Spacer(minLength: 10)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 5) {
                Text(eyebrow)
                    .font(.caption.weight(.bold))
                    .tracking(0.8)
                    .textCase(.uppercase)
                    .foregroundStyle(accent)

                Text(title)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Text(summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            Text(auxiliaryText)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: 252, alignment: .leading)
        .frame(minHeight: 186, alignment: .leading)
        .padding(18)
        .background(cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(accent.opacity(0.12), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.10), radius: 12, y: 6)
    }

    private var recommendationIcon: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(accent.opacity(0.12))
                .frame(width: 46, height: 46)

            Image(systemName: symbolName)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(accent)
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 24, style: .continuous)
            .fill(AppDesign.Palette.elevatedBackground)
            .overlay {
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                accent.opacity(0.10),
                                AppDesign.Palette.elevatedBackground.opacity(0.98),
                                .white.opacity(0.02)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
    }
}
