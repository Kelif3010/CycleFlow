import SwiftUI

struct NutritionRecommendationDetailSheet: View {
    @Environment(\.dismiss) private var dismiss

    let phase: CyclePhase
    let cycleDay: Int
    let recommendation: TodayViewModel.NutritionRecommendation

    private var tip: NutritionTip { recommendation.tip }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    
                    // Editorial Hero Section
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("\(phase.localizedName) · Tag \(cycleDay)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(phase.accentColor)
                                .textCase(.uppercase)
                                .tracking(1.2)
                            Spacer()
                            Image(systemName: "leaf.fill")
                                .font(.headline)
                                .foregroundStyle(phase.accentColor.opacity(0.4))
                        }
                        
                        Text(tip.title)
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                            .lineLimit(3)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        Text(recommendation.context ?? tip.explanation)
                            .font(.title3.weight(.medium))
                            .foregroundStyle(.secondary)
                            .lineSpacing(4)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 4)
                    }
                    .padding(.top, 20)
                    
                    // Food Tags as floating elements
                    if !foodItems.isEmpty {
                        VStack(alignment: .leading, spacing: 16) {
                            Text(String(localized: "today.recommendations.nutrition.foodsTitle", defaultValue: "Im Fokus heute"))
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(phase.accentColor)
                                .textCase(.uppercase)
                                .tracking(0.8)
                            
                            FlowLayout(spacing: 12) {
                                ForEach(foodItems, id: \.self) { item in
                                    Text(item)
                                        .font(.headline.weight(.semibold))
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 14)
                                        .background(phase.accentColor.opacity(0.12), in: Capsule())
                                        .foregroundStyle(phase.accentColor)
                                }
                            }
                        }
                        .padding(.top, 10)
                    }

                    Spacer(minLength: 40)
                    
                    // Minimalist Trust Footer
                    Text(String(localized: "today.recommendations.nutrition.trust", defaultValue: "CycleFlow zeigt hier phasenbasierte Hinweise und bereits geloggte Muster. Das ersetzt keine medizinische Beratung."))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
                .padding(AppDesign.Spacing.screenPadding)
            }
            .background(phase.accentColor.opacity(0.03))
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        }
    }

    private var foodItems: [String] {
        tip.exampleFoods
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { $0.isEmpty == false }
    }
}

struct RecoveryRecommendationDetailSheet: View {
    @Environment(\.dismiss) private var dismiss

    let phase: CyclePhase
    let cycleDay: Int
    let dailyDecision: TodayViewModel.DailyDecision?
    let recoveryDetailData: TodayViewModel.RecoveryDetailData
    let healthContext: DailyHealthContext?
    let checkin: MorningCheckinData?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    
                    // Briefing Hero
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("\(phase.localizedName) · Tag \(cycleDay)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(accentColor)
                                .textCase(.uppercase)
                                .tracking(1.2)
                            Spacer()
                            Image(systemName: recoverySymbolName)
                                .font(.headline)
                                .foregroundStyle(accentColor.opacity(0.4))
                        }
                        
                        Text(briefingHeadline)
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                            .lineLimit(4)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        Text(dataSourceInfo)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                            .padding(.top, 4)
                    }
                    .padding(.top, 20)

                    if hasRecoveryMetrics {
                        // Asymmetrical Glass Grid
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                            
                            // Sleep Card (Full width if no HRV, otherwise half)
                            RecoveryGlassCard(
                                title: String(localized: "today.recovery.sleepAnalysis", defaultValue: "Schlaf"),
                                value: sleepDurationText ?? "--",
                                detail: sleepDeltaText ?? String(localized: "today.recovery.sleepDeltaUnavailable", defaultValue: "Kein Vergleich"),
                                accent: accentColor
                            )
                            
                            // HRV Card
                            if recoveryDetailData.hrvValue != nil {
                                RecoveryGlassCard(
                                    title: String(localized: "today.recovery.hrv.today", defaultValue: "HRV"),
                                    value: hrvValue + " ms",
                                    detail: String(localized: "today.recovery.hrv.trust", defaultValue: "Apple Health"),
                                    accent: accentColor
                                )
                            }
                            
                            // Stress Card
                            RecoveryGlassCard(
                                title: String(localized: "today.recovery.stress", defaultValue: "Stress"),
                                value: stressLevelText ?? "--",
                                detail: String(localized: "today.recovery.stress.source", defaultValue: "Check-in"),
                                accent: accentColor
                            )
                            
                            // Deep Sleep Card
                            RecoveryGlassCard(
                                title: String(localized: "today.recovery.deepSleep", defaultValue: "Tiefschlaf"),
                                value: deepSleepPercentageText ?? "--",
                                detail: String(localized: "today.recovery.quality", defaultValue: "Qualität: ") + (sleepQualityText ?? "--"),
                                accent: accentColor
                            )
                        }
                    } else {
                        RecoveryNoDataCard()
                    }

                    // App Intelligence Quote (Replaces Dr. Lena Meier)
                    VStack(alignment: .leading, spacing: 16) {
                        Image(systemName: "sparkles")
                            .font(.title2)
                            .foregroundStyle(accentColor)
                        
                        Text(phaseExpertTip)
                            .font(.system(size: 20, weight: .medium, design: .serif))
                            .italic()
                            .foregroundStyle(.primary)
                            .lineSpacing(6)
                    }
                    .padding(.vertical, 20)

                    Spacer(minLength: 40)
                    
                    // Minimalist Trust Footer
                    Text(String(localized: "today.recommendations.recovery.trust", defaultValue: "CycleFlow interpretiert deine Gesundheitsdaten. Dies ersetzt keine ärztliche Diagnose."))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
                .padding(AppDesign.Spacing.screenPadding)
            }
            .background(accentColor.opacity(0.03))
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        }
    }

    private var briefingHeadline: String {
        if let checkin, let sleep = recoveryDetailData.sleepHours {
            if checkin.stressLevel > 3 {
                return String(localized: "today.recovery.briefing.stress", defaultValue: "Du hast geschlafen, aber dein Körper signalisiert heute Stress.")
            } else if sleep > 7 {
                return String(localized: "today.recovery.briefing.good", defaultValue: "Gute Erholung. Dein Körper ist heute belastbar.")
            }
        }
        
        switch dailyDecision?.kind {
        case .push:
            return String(localized: "today.recommendations.recovery.hero.push", defaultValue: "Stabile Signale. Du kannst heute ans Limit gehen.")
        case .moderate:
            return String(localized: "today.recommendations.recovery.hero.moderate", defaultValue: "Gemischte Signale. Finde heute ein gutes Mittelmaß.")
        case .recovery:
            return String(localized: "today.recommendations.recovery.hero.recovery", defaultValue: "Dein Körper verlangt heute nach aktiver Erholung.")
        case nil:
            return String(localized: "today.recommendations.recovery.defaultTitle", defaultValue: "Dein täglicher Gesundheits-Kontext.")
        }
    }

    private var recoverySymbolName: String {
        switch dailyDecision?.kind {
        case .push: return "bolt.heart.fill"
        case .moderate: return "waveform.path.ecg"
        case .recovery: return "figure.mind.and.body"
        case nil: return "heart.fill"
        }
    }

    private var accentColor: Color {
        switch dailyDecision?.kind {
        case .push: return phase.accentColor
        case .moderate: return phase.accentColor.opacity(0.9)
        case .recovery: return phase == .menstruation ? CyclePhase.menstruation.accentColor : CyclePhase.luteal.accentColor
        case nil: return phase.accentColor
        }
    }

    private var dataSourceInfo: String {
        var sources: [String] = []
        if healthContext != nil { sources.append("Apple Health") }
        if checkin != nil { sources.append("Check-in") }
        sources.append("Phase")
        return sources.joined(separator: " · ")
    }

    private var hasRecoveryMetrics: Bool {
        healthContext != nil || checkin != nil || recoveryDetailData.sleepHours != nil || recoveryDetailData.hrvValue != nil
    }

    private var hrvValue: String {
        if let hrv = recoveryDetailData.hrvValue { return String(format: "%.0f", hrv) }
        return "--"
    }

    private var phaseExpertTip: String {
        switch phase {
        case .follicular: return String(localized: "today.recovery.expert.follicular", defaultValue: "In der Follikelphase sorgt der Anstieg von Östrogen für eine effizientere Zellreparatur. Dein Körper verwertet Proteine jetzt schneller.")
        case .ovulation: return String(localized: "today.recovery.expert.ovulation", defaultValue: "Dein Testosteron-Peak heute sorgt für maximale Kraft, erfordert aber auch eine bewusste Cooldown-Phase für das Nervensystem.")
        case .luteal: return String(localized: "today.recovery.expert.luteal", defaultValue: "Progesteron erhöht deine Körpertemperatur leicht. Das kann deinen Ruhepuls heben – achte heute auf ausreichend Hydrierung.")
        case .menstruation: return String(localized: "today.recovery.expert.menstruation", defaultValue: "Dein Körper leistet gerade Schwerstarbeit bei der Schleimhaut-Erneuerung. Gönne dir heute die nötige Ruhe.")
        }
    }

    private var sleepDurationText: String? {
        guard let sleep = recoveryDetailData.sleepHours else { return nil }
        let totalMinutes = max(Int((sleep * 60).rounded()), 0)
        return "\(totalMinutes / 60)h \(totalMinutes % 60)m"
    }

    private var sleepDeltaText: String? {
        guard let sleepComparisonMinutes = recoveryDetailData.sleepComparisonMinutes else { return nil }
        if sleepComparisonMinutes == 0 { return String(localized: "today.recovery.sleepDelta.same", defaultValue: "Wie Durchschnitt") }
        let prefix = sleepComparisonMinutes > 0 ? "+" : "-"
        return "\(prefix)\(abs(sleepComparisonMinutes))m vs. Ø"
    }

    private var deepSleepPercentageText: String? {
        recoveryDetailData.deepSleepPercentage.map { "\($0)%" }
    }

    private var sleepQualityText: String? {
        guard let checkin else { return nil }
        return "\(checkin.sleepQuality)/5"
    }

    private var stressLevelText: String? {
        guard let checkin else { return nil }
        switch checkin.stressLevel {
        case ...2: return String(localized: "checkin.stress.low", defaultValue: "Niedrig")
        case 3: return String(localized: "confidence.medium", defaultValue: "Mittel")
        default: return String(localized: "checkin.stress.high", defaultValue: "Hoch")
        }
    }
}

private struct RecoveryGlassCard: View {
    let title: String
    let value: String
    let detail: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.caption.weight(.bold))
                .textCase(.uppercase)
                .tracking(0.5)
                .foregroundStyle(accent.opacity(0.8))
            
            Text(value)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.8)
                .lineLimit(1)
            
            Text(detail)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            LinearGradient(
                colors: [
                    accent.opacity(0.12),
                    accent.opacity(0.04)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.white.opacity(0.2), lineWidth: 1)
        }
    }
}

private struct NutritionTipDetailRow: View {
    let tip: NutritionTip
    let phase: CyclePhase
    let isHighlighted: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(tip.title)
                        .font(.headline.weight(.semibold))
                    Text(tip.explanation)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 12)

                if isHighlighted {
                    Text(String(localized: "today.recommendations.selected", defaultValue: "Heute"))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(phase.accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(phase.accentColor.opacity(0.10), in: Capsule())
                }
            }

            Text(tip.exampleFoods)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            isHighlighted ? phase.accentColor.opacity(0.08) : AppDesign.Palette.cardBackground,
            in: RoundedRectangle(cornerRadius: 22, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(isHighlighted ? phase.accentColor.opacity(0.20) : Color.primary.opacity(0.04), lineWidth: 1)
        }
    }
}

private struct RecoverySignalItem: Identifiable {
    let title: String
    let value: String
    let detail: String
    let symbolName: String

    var id: String { "\(title)-\(value)-\(detail)" }
}

private struct RecoveryNoDataCard: View {
    var body: some View {
        ContentUnavailableView(
            String(localized: "today.recommendations.recovery.noData.title", defaultValue: "Noch keine Tagesdaten"),
            systemImage: "waveform.path.ecg",
            description: Text(
                String(
                    localized: "today.recommendations.recovery.noData.body",
                    defaultValue: "Die Einordnung basiert im Moment nur auf Phase und optionalem Check-in. Mit Apple Health werden hier Schlaf, HRV und Ruhepuls sichtbar."
                )
            )
        )
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

private struct RecoveryRecommendationRowModel: Identifiable {
    let title: String
    let message: String
    let icon: String
    let isHighlighted: Bool

    var id: String { "\(title)-\(message)" }
}

@ViewBuilder
private func detailSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
    VStack(alignment: .leading, spacing: 12) {
        Text(title)
            .font(.headline.weight(.semibold))

        content()
    }
}

@ViewBuilder
private func trustFooter(text: String) -> some View {
    HStack(alignment: .top, spacing: 10) {
        Image(systemName: "checkmark.shield")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.top, 1)

        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(16)
    .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
}
