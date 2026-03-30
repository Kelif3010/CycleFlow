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
                VStack(alignment: .leading, spacing: 22) {
                    recommendationHero

                    detailSection(
                        title: String(localized: "today.recommendations.nutrition.whyTitle", defaultValue: "Warum heute?")
                    ) {
                        Text(recommendation.context ?? fallbackNutritionContext)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    detailSection(
                        title: String(localized: "today.recommendations.nutrition.foodsTitle", defaultValue: "Beispiel-Lebensmittel")
                    ) {
                        FlowLayout(spacing: 10) {
                            ForEach(foodItems, id: \.self) { item in
                                Text(item)
                                    .font(.subheadline.weight(.medium))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 10)
                                    .background(phase.accentColor.opacity(0.10), in: Capsule())
                                    .foregroundStyle(phase.accentColor)
                            }
                        }
                    }

                    detailSection(
                        title: String(localized: "today.recommendations.nutrition.moreTitle", defaultValue: "Weitere passende Optionen")
                    ) {
                        VStack(spacing: 12) {
                            ForEach(phase.nutritionTips) { phaseTip in
                                NutritionTipDetailRow(tip: phaseTip, phase: phase, isHighlighted: phaseTip.id == tip.id)
                            }
                        }
                    }

                    trustFooter(
                        text: String(
                            localized: "today.recommendations.nutrition.trust",
                            defaultValue: "CycleFlow zeigt hier phasenbasierte Hinweise und bereits geloggte Muster. Das ersetzt keine medizinische Beratung."
                        )
                    )
                }
                .padding(AppDesign.Spacing.screenPadding)
                .padding(.bottom, 32)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle(String(localized: "today.recommendations.nutrition", defaultValue: "Ernährung"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) {
                        dismiss()
                    }
                }
            }
        }
    }

    private var recommendationHero: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top) {
                ZStack {
                    Circle()
                        .fill(phase.secondaryColor.opacity(0.24))
                        .frame(width: 54, height: 54)

                    Image(systemName: "leaf.fill")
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
                Text(tip.title)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)

                Text(tip.explanation)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(24)
        .background(
            LinearGradient(
                colors: [
                    phase.accentColor.opacity(0.20),
                    phase.secondaryColor.opacity(0.75)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 30, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .strokeBorder(phase.accentColor.opacity(0.18), lineWidth: 1)
        }
    }

    private var fallbackNutritionContext: String {
        String(
            localized: "today.recommendations.nutrition.phaseFallback",
            defaultValue: "Dieser Hinweis ist an deine aktuelle Zyklusphase gekoppelt und wird nicht als medizinische Aussage dargestellt."
        )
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
                    recoveryHero

                    if hasRecoveryMetrics {
                        metricCards
                        hrvInsightSection
                    } else {
                        RecoveryNoDataCard()
                    }

                    VStack(alignment: .leading, spacing: 18) {
                        Text(String(localized: "today.recommendations.recovery.actionTitle", defaultValue: "Empfehlungen für heute"))
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .padding(.horizontal, 4)

                        VStack(spacing: 4) {
                            ForEach(recommendationRows) { row in
                                RecoveryRecommendationRow(row: row, accent: accentColor)
                            }
                        }
                    }

                    expertTipCard
                }
                .padding(AppDesign.Spacing.screenPadding)
                .padding(.bottom, 40)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle(String(localized: "today.recommendations.recovery", defaultValue: "Erholung & Energie"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) {
                        dismiss()
                    }
                }
            }
        }
    }

    private var recoveryHero: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(accentColor.opacity(0.04))
                    .frame(width: 264, height: 264)
                    .blur(radius: 20)

                Circle()
                    .stroke(AppDesign.Palette.cardBackground.opacity(0.5), lineWidth: 10)
                    .frame(width: 216, height: 216)

                Circle()
                    .trim(from: 0, to: heroRingProgress)
                    .stroke(
                        LinearGradient(
                            colors: [accentColor.opacity(0.5), accentColor],
                            startPoint: .top,
                            endPoint: .bottom
                        ),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 216, height: 216)
                    .shadow(color: accentColor.opacity(0.25), radius: 12)

                VStack(spacing: 6) {
                    Text(heroTitle)
                        .font(.system(size: 42, weight: .black, design: .rounded))
                        .foregroundStyle(accentColor)

                    Text(heroGaugeCaption)
                        .font(.caption2.weight(.bold))
                        .tracking(2)
                        .textCase(.uppercase)
                        .foregroundStyle(.secondary)
                }
            }

            // Phase badge unterhalb des Rings
            HStack(spacing: 6) {
                Text(phase.localizedName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(accentColor)

                Text("·")
                    .foregroundStyle(.secondary)

                HStack(spacing: 3) {
                    Image(systemName: "info.circle.fill")
                        .font(.caption2)
                    Text(dataSourceInfo)
                        .font(.caption2.weight(.semibold))
                }
                .foregroundStyle(accentColor.opacity(0.8))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(accentColor.opacity(0.08), in: Capsule())
        }
        .frame(maxWidth: .infinity)
        .padding(.top, -10)
        .padding(.bottom, 4)
    }

    private var metricCards: some View {
        VStack(spacing: 16) {
            RecoveryMetricCard(
                title: String(localized: "today.recovery.sleepAnalysis", defaultValue: "Schlafanalyse"),
                symbolName: "bed.double.fill",
                accent: accentColor
            ) {
                VStack(alignment: .leading, spacing: 16) {
                    Text(sleepDurationText ?? "--")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(.primary)

                    if let sleepDeltaText {
                        Label(sleepDeltaText, systemImage: sleepComparisonMinutes == 0 ? "equal" : "arrow.left.and.right")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(accentColor)
                    } else {
                        Text(String(localized: "today.recovery.sleepDeltaUnavailable", defaultValue: "Noch kein Vergleich zum Durchschnitt"))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 24) {
                        if let bedtime = bedtimeText {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(String(localized: "today.recovery.bedtime", defaultValue: "Bettzeit"))
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                    .tracking(0.6)
                                Text(bedtime)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                            }
                        }

                        if let wake = wakeTimeText {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(String(localized: "today.recovery.wakeTime", defaultValue: "Aufstehen"))
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                    .tracking(0.6)
                                Text(wake)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                            }
                        }
                    }
                }
            }

            RecoveryMetricCard(
                title: String(localized: "today.recovery.deepSleep", defaultValue: "Tiefschlaf"),
                symbolName: "moon.stars.fill",
                accent: accentColor
            ) {
                HStack(alignment: .top, spacing: 18) {
                    RecoveryMetricValueRow(
                        label: String(localized: "today.recovery.deepSleepValue", defaultValue: "Anteil"),
                        value: deepSleepPercentageText ?? "--",
                        detail: deepSleepDetailText
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)

                    RecoveryMetricValueRow(
                        label: String(localized: "today.recovery.quality", defaultValue: "Qualität"),
                        value: sleepQualityText ?? "--",
                        detail: sleepQualityDetailText
                    )
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            RecoveryMetricCard(
                title: String(localized: "today.recovery.stress", defaultValue: "Stresslevel"),
                symbolName: "brain.head.profile",
                accent: accentColor
            ) {
                VStack(alignment: .leading, spacing: 14) {
                    Text(stressLevelText ?? String(localized: "today.recovery.stressUnavailable", defaultValue: "Kein Check-in"))
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(accentColor)

                    Text(stressDetailText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let stressSourceText {
                        Label(stressSourceText, systemImage: "person.crop.circle.badge.checkmark")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var hrvInsightSection: some View {
        HStack(alignment: .top, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(hrvValue)
                        .font(.system(size: 34, weight: .black, design: .rounded))
                        .foregroundStyle(accentColor)
                    Text("ms")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                }

                Text(String(localized: "today.recovery.hrv.today", defaultValue: "HRV Heute"))
                    .font(.caption2).fontWeight(.bold)
                    .tracking(1)
                    .textCase(.uppercase)
                    .foregroundStyle(.secondary)
            }

            Rectangle()
                .fill(Color.primary.opacity(0.08))
                .frame(width: 1, height: 52)

            VStack(alignment: .leading, spacing: 10) {
                Text(hrvExplanationText)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Label(
                    String(localized: "today.recovery.hrv.trust", defaultValue: "Messwert aus Apple Health, sinnvoll vor allem im Verlauf."),
                    systemImage: "heart.text.square"
                )
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            }
        }
        .padding(24)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(accentColor)
                .frame(width: 4)
                .padding(.vertical, 20)
        }
    }

    private var expertTipCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            Image(systemName: "quote.opening")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(accentColor.opacity(0.4))

            Text(phaseExpertTip)
                .font(.system(size: 18, weight: .medium, design: .serif))
                .italic()
                .foregroundStyle(.primary)
                .lineSpacing(4)

            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(accentColor.opacity(0.15))
                        .frame(width: 44, height: 44)
                    Image(systemName: "person.badge.shield.checkmark.fill")
                        .foregroundStyle(accentColor)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dr. Lena Meier")
                        .font(.system(size: 14, weight: .bold))
                    Text(String(localized: "today.recovery.expert.title", defaultValue: "FemFit Expertin"))
                        .font(.caption2.weight(.bold))
                        .tracking(0.5)
                        .textCase(.uppercase)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(28)
        .background {
            ZStack {
                AppDesign.Palette.cardBackground
                accentColor.opacity(0.05)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(accentColor.opacity(0.15), lineWidth: 1)
        }
    }

    private var dataSourceInfo: String {
        var sources: [String] = []
        if healthContext != nil { sources.append("Health") }
        if checkin != nil { sources.append("Check-in") }
        sources.append("Phase")
        return sources.joined(separator: " + ")
    }

    private var hrvValue: String {
        if let hrv = recoveryDetailData.hrvValue {
            return String(format: "%.0f", hrv)
        }
        return "--"
    }

    private var phaseExpertTip: String {
        switch phase {
        case .follicular:
            return String(localized: "today.recovery.expert.follicular", defaultValue: "In der Follikelphase sorgt der Anstieg von Östrogen für eine effizientere Zellreparatur. Dein Körper verwertet Proteine jetzt schneller.")
        case .ovulation:
            return String(localized: "today.recovery.expert.ovulation", defaultValue: "Dein Testosteron-Peak heute sorgt für maximale Kraft, erfordert aber auch eine bewusste Cooldown-Phase für das Nervensystem.")
        case .luteal:
            return String(localized: "today.recovery.expert.luteal", defaultValue: "Progesteron erhöht deine Körpertemperatur leicht. Das kann deinen Ruhepuls heben – achte heute auf ausreichend Hydrierung.")
        case .menstruation:
            return String(localized: "today.recovery.expert.menstruation", defaultValue: "Dein Körper leistet gerade Schwerstarbeit bei der Gebärmutterschleimhaut-Erneuerung. Gönne dir heute die nötige Ruhe.")
        }
    }

    private var heroRingProgress: CGFloat {
        switch dailyDecision?.kind {
        case .push:
            return 0.85
        case .moderate:
            return 0.65
        case .recovery:
            return 0.40
        case nil:
            return 0.50
        }
    }

    private var heroGaugeCaption: String {
        String(localized: "today.recommendations.recovery.gaugeCaption", defaultValue: "Einordnung heute")
    }

    private var hasRecoveryMetrics: Bool {
        healthContext != nil || checkin != nil || recoveryDetailData.sleepHours != nil || recoveryDetailData.hrvValue != nil
    }

    private var sleepDurationText: String? {
        guard let sleep = recoveryDetailData.sleepHours else { return nil }
        return formattedHoursMinutes(for: sleep)
    }

    private var sleepComparisonMinutes: Int? {
        recoveryDetailData.sleepComparisonMinutes
    }

    private var sleepDeltaText: String? {
        guard let sleepComparisonMinutes else { return nil }
        if sleepComparisonMinutes == 0 {
            return String(localized: "today.recovery.sleepDelta.same", defaultValue: "Wie dein Durchschnitt")
        }

        let prefix = sleepComparisonMinutes > 0 ? "+" : "-"
        return "\(prefix)\(abs(sleepComparisonMinutes))m vs. Durchschnitt"
    }

    private var bedtimeText: String? {
        guard let sleepStartDate = healthContext?.sleepStartDate else { return nil }
        return sleepStartDate.formatted(date: .omitted, time: .shortened)
    }

    private var wakeTimeText: String? {
        guard let wakeUpDate = healthContext?.wakeUpDate else { return nil }
        return wakeUpDate.formatted(date: .omitted, time: .shortened)
    }

    private var deepSleepPercentageText: String? {
        recoveryDetailData.deepSleepPercentage.map { "\($0)%" }
    }

    private var deepSleepDetailText: String {
        guard let deepMinutes = healthContext?.deepSleepMinutes else {
            return String(localized: "today.recovery.deepSleepUnavailable", defaultValue: "Noch keine Tiefschlafdaten")
        }

        return "\(Int(deepMinutes.rounded())) min Apple Health"
    }

    private var sleepQualityText: String? {
        guard let checkin else { return nil }
        return "\(checkin.sleepQuality)/5"
    }

    private var sleepQualityDetailText: String {
        checkin == nil
            ? String(localized: "today.recovery.sleepQualityUnavailable", defaultValue: "Noch kein Morgen-Check-in")
            : String(localized: "today.recovery.sleepQualityCheckin", defaultValue: "subjektiv aus deinem Check-in")
    }

    private var stressLevelText: String? {
        guard let checkin else { return nil }

        switch checkin.stressLevel {
        case ...2:
            return String(localized: "checkin.stress.low", defaultValue: "Niedrig")
        case 3:
            return String(localized: "confidence.medium", defaultValue: "Mittel")
        default:
            return String(localized: "checkin.stress.high", defaultValue: "Hoch")
        }
    }

    private var stressSourceText: String? {
        guard checkin != nil else { return nil }
        return String(localized: "today.recovery.stress.source", defaultValue: "Basierend auf deinem Check-in")
    }

    private var stressDetailText: String {
        guard let checkin else {
            return String(
                localized: "today.recovery.stress.noDataBody",
                defaultValue: "Ohne Morgen-Check-in zeigt CycleFlow hier bewusst keinen Stresswert an. Die Phase allein reicht dafuer nicht."
            )
        }

        let phaseContext = String(
            localized: "today.recovery.stress.phaseContext",
            defaultValue: "Die Zyklusphase liefert dabei nur zusaetzlichen Kontext."
        )

        switch checkin.stressLevel {
        case ...2:
            return String(
                localized: "today.recovery.stress.lowBody",
                defaultValue: "Dein Check-in wirkt heute eher ruhig. \(phaseContext)"
            )
        case 3:
            return String(
                localized: "today.recovery.stress.mediumBody",
                defaultValue: "Dein Check-in zeigt mittlere Belastung. Plane heute eher mit klarer Struktur als mit harten Spitzen. \(phaseContext)"
            )
        default:
            return String(
                localized: "today.recovery.stress.highBody",
                defaultValue: "Dein Check-in zeigt heute erhoehten Stress. Mehr Puffer und etwas weniger Intensitaet koennen sinnvoll sein. \(phaseContext)"
            )
        }
    }

    private var hrvExplanationText: String {
        guard recoveryDetailData.hrvValue != nil else {
            return String(
                localized: "today.recovery.hrv.unavailable",
                defaultValue: "Wenn Apple Health HRV-Daten liefert, erscheint hier dein aktueller Messwert."
            )
        }

        return String(
            localized: "today.recovery.hrv.body",
            defaultValue: "HRV ist hier ein einzelner Messwert aus Apple Health. Fuer eine belastbare Einordnung ist vor allem der Verlauf zusammen mit Schlaf, Ruhepuls und deinem Check-in wichtig."
        )
    }

    private func formattedHoursMinutes(for hours: Double) -> String {
        let totalMinutes = max(Int((hours * 60).rounded()), 0)
        let hourValue = totalMinutes / 60
        let minuteValue = totalMinutes % 60
        return "\(hourValue)h \(minuteValue)m"
    }

    private var recommendationRows: [RecoveryRecommendationRowModel] {
        let icons = ["figure.walk", "figure.cooldown", "fork.knife"]
        return actionSuggestions.enumerated().map { index, suggestion in
            RecoveryRecommendationRowModel(
                title: index == 0
                    ? String(localized: "today.recommendations.recovery.rowTitle.primary", defaultValue: "Heute priorisieren")
                    : index == 1
                    ? String(localized: "today.recommendations.recovery.rowTitle.training", defaultValue: "Im Training")
                    : String(localized: "today.recommendations.recovery.rowTitle.adjustment", defaultValue: "Wenn es anders fühlt"),
                message: suggestion,
                icon: icons[min(index, icons.count - 1)],
                isHighlighted: index == 0
            )
        }
    }

    private var heroTitle: String {
        if let dailyDecision {
            switch dailyDecision.kind {
            case .push:
                return String(localized: "today.recommendations.recovery.hero.push", defaultValue: "Stabil")
            case .moderate:
                return String(localized: "today.recommendations.recovery.hero.moderate", defaultValue: "Dosiert")
            case .recovery:
                return String(localized: "today.recommendations.recovery.hero.recovery", defaultValue: "Ruhiger")
            }
        }
        return String(localized: "today.recommendations.recovery.defaultTitle", defaultValue: "Kontext")
    }

    private var accentColor: Color {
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

    private var actionSuggestions: [String] {
        if let dailyDecision {
            return [
                dailyDecision.kind.primaryActionHint,
                dailyDecision.kind.workoutSuggestion(for: phase, goal: dailyDecision.trainingGoal),
                String(localized: "today.recommendations.recovery.action.generic", defaultValue: "Wenn sich dein Körper heute anders anfühlt als erwartet, richte dich lieber nach deinem Gefühl.")
            ]
        }
        return [
            String(localized: "today.recommendations.recovery.action.phaseOnly", defaultValue: "Nutze die Phase als Kontext, nicht als starre Vorgabe."),
            String(localized: "today.recommendations.recovery.action.checkinPrompt", defaultValue: "Ein kurzer Morgen-Check-in macht die Empfehlung persönlicher.")
        ]
    }
}

private struct RecoveryRecommendationRow: View {
    let row: RecoveryRecommendationRowModel
    let accent: Color

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(accent.opacity(row.isHighlighted ? 0.14 : 0.08))
                    .frame(width: 44, height: 44)

                Image(systemName: row.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(accent)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(row.title)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)

                Text(row.message)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            row.isHighlighted ? accent.opacity(0.07) : Color.clear,
            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
        )
        .overlay {
            if row.isHighlighted {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(accent.opacity(0.18), lineWidth: 1)
            }
        }
    }
}

private struct RecoveryMetricCard<Content: View>: View {
    let title: String
    let symbolName: String
    let accent: Color
    let content: Content

    init(title: String, symbolName: String, accent: Color, @ViewBuilder content: () -> Content) {
        self.title = title
        self.symbolName = symbolName
        self.accent = accent
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .center) {
                Image(systemName: symbolName)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(accent)

                Text(title)
                    .font(.caption.weight(.bold))
                    .tracking(1)
                    .textCase(.uppercase)
                    .foregroundStyle(.secondary)

                Spacer()
            }

            content

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.05), lineWidth: 1)
        }
    }
}

private struct RecoveryMetricPill: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.8)

            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(AppDesign.Palette.elevatedBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct RecoveryMetricValueRow: View {
    let label: String
    let value: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.8)

                Spacer()

                Text(value)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.primary)
            }

            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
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
