import SwiftUI
import Charts

struct MusterDetailSheet: View {
    @Environment(\.dismiss) private var dismiss

    let pattern: InsightsViewModel.SymptomPattern
    let cycleEntries: [CycleEntry]
    let cycleCount: Int
    let settings: CycleSettings

    // MARK: - Phase Detection

    /// Bestimmt die dominante Phase basierend auf dem Peak-Fenster
    private var peakPhase: CyclePhase {
        let day = pattern.peakWindowStart
        let total = settings.manualCycleLength ?? 28
        let pd = settings.manualPeriodDuration ?? 5
        if day <= pd { return .menstruation }
        let ovDay = total / 2
        if day < ovDay - 1 { return .follicular }
        if day <= ovDay + 1 { return .ovulation }
        return .luteal
    }

    private var phaseColor: Color { peakPhase.accentColor }
    private var phaseSecondary: Color { peakPhase.secondaryColor }

    private var totalEntries: Int {
        cycleEntries.filter { $0.symptoms.contains(pattern.symptom) }.count
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    heroSection
                    chartSection
                    bentoStats
                    empfehlungenSection
                    quoteFooter
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
            .background(AppDesign.Palette.screenBackground.ignoresSafeArea())
            .navigationTitle(String(localized: "muster.title", defaultValue: "Muster-Analyse"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) { dismiss() }
                        .fontWeight(.semibold)
                        .foregroundStyle(phaseColor)
                }
            }
        }
    }

    // MARK: - Hero Section

    private var heroSection: some View {
        ZStack(alignment: .topLeading) {
            // Ambient glow
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [phaseColor.opacity(0.18), phaseSecondary.opacity(0.08)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .blur(radius: 1)

            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 6) {
                        // Phase chip
                        Text(peakPhase.localizedName.uppercased())
                            .font(.caption.weight(.bold))
                            .foregroundStyle(phaseColor)
                            .tracking(1.2)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(phaseColor.opacity(0.15), in: Capsule())

                        Text(String(format: String(localized: "muster.hero.symptomPattern", defaultValue: "%@-Muster"), pattern.symptom.localizedName))
                            .font(.system(size: 26, weight: .heavy, design: .rounded))
                            .foregroundStyle(phaseColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer()

                    // Factual count
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(pattern.matchingCycles)")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(phaseColor)
                        Text(String(format: String(localized: "muster.hero.cycleCount", defaultValue: "von %d\nZyklen"), pattern.totalCycles))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.trailing)
                    }
                }

                Text(contextText)
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(phaseColor.opacity(0.14))
                            .frame(width: 40, height: 40)
                        Image(systemName: symptomSymbol)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(phaseColor)
                    }
                    Text(String(format: String(localized: "muster.hero.dataSource", defaultValue: "Analysiert aus %d Einträgen über %d Zyklen."), totalEntries, cycleCount))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .italic()
                }
                .padding(.top, 4)
            }
            .padding(22)
        }
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .strokeBorder(phaseColor.opacity(0.15), lineWidth: 1)
        }
    }

    // MARK: - Chart Section

    private var chartSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "muster.chart.title", defaultValue: "Auftreten im Zyklus"))
                .font(.system(size: 18, weight: .bold, design: .rounded))

            VStack(spacing: 0) {
                cycleBarChart
                    .frame(height: 140)
                    .padding(16)

                HStack {
                    Text(String(localized: "muster.chart.day1", defaultValue: "Tag 1"))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                    Spacer()
                    Text(String(format: String(localized: "muster.chart.peak", defaultValue: "%@ (Peak)"), peakPhase.localizedName.uppercased()))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(phaseColor)
                    Spacer()
                    Text(String(format: String(localized: "muster.chart.lastDay", defaultValue: "Tag %d"), settings.manualCycleLength ?? 28))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 14)
            }
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }

    private var cycleBarChart: some View {
        let total = settings.manualCycleLength ?? 28
        let peakStart = pattern.peakWindowStart
        let peakEnd = pattern.peakWindowEnd
        let peakMid = (peakStart + peakEnd) / 2
        let accent = phaseColor

        return GeometryReader { geo in
            let barWidth = max(2.0, (geo.size.width - CGFloat(total - 1) * 2.0) / CGFloat(total))
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(1...total, id: \.self) { day in
                    let isPeak = day >= peakStart && day <= peakEnd
                    let nearPeak = abs(day - peakMid)
                    let fraction: Double = {
                        if isPeak { return 0.85 }
                        if nearPeak <= 3 { return max(0.10, 0.65 - Double(nearPeak) * 0.15) }
                        return max(0.06, 0.30 - Double(min(nearPeak, 12)) * 0.02)
                    }()
                    let barColor = isPeak ? accent : Color.primary.opacity(0.12)
                    let shadowColor = isPeak ? accent.opacity(0.4) : Color.clear

                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(barColor)
                        .frame(width: barWidth, height: geo.size.height * fraction)
                        .shadow(color: shadowColor, radius: 6, x: 0, y: 0)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
    }

    // MARK: - Bento Stats

    private var bentoStats: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "muster.stats.title", defaultValue: "Fakten"))
                .font(.system(size: 18, weight: .bold, design: .rounded))

            HStack(spacing: 12) {
                // Zyklus-Häufigkeit
                VStack(alignment: .leading, spacing: 0) {
                    ZStack {
                        Circle()
                            .fill(phaseColor.opacity(0.12))
                            .frame(width: 36, height: 36)
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(phaseColor)
                    }
                    Spacer()
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(pattern.matchingCycles) / \(pattern.totalCycles)")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        Text(String(localized: "muster.stats.cycles", defaultValue: "Zyklen"))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity)
                .aspectRatio(1, contentMode: .fit)
                .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                VStack(spacing: 12) {
                    // Peak-Fenster
                    VStack(alignment: .leading, spacing: 4) {
                        Text(String(localized: "muster.stats.peakWindow", defaultValue: "Peak-Fenster"))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .tracking(0.6)
                            .textCase(.uppercase)
                        Text(String(format: String(localized: "muster.stats.dayRange", defaultValue: "Tag %d–%d"), pattern.peakWindowStart, pattern.peakWindowEnd))
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        Text(peakPhase.localizedName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(phaseColor)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))

                    // Einträge gesamt
                    VStack(alignment: .leading, spacing: 4) {
                        Text(String(localized: "muster.stats.entries", defaultValue: "Einträge"))
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .tracking(0.6)
                            .textCase(.uppercase)
                        Text("\(totalEntries)")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        Text(String(localized: "muster.stats.loggedDays", defaultValue: "geloggte Tage"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Empfehlungen

    private var empfehlungenSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(String(localized: "muster.recommendations.title", defaultValue: "Empfehlungen"))
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                Spacer()
                Text(String(localized: "muster.recommendations.badge", defaultValue: "Expert-Rat"))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(phaseSecondary)
                    .tracking(1.0)
                    .textCase(.uppercase)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(phaseColor.opacity(0.10), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            }

            VStack(spacing: 10) {
                ForEach(tipCards, id: \.title) { card in
                    HStack(alignment: .top, spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(card.iconColor.opacity(0.12))
                                .frame(width: 40, height: 40)
                            Image(systemName: card.icon)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(card.iconColor)
                        }
                        .flexibleDetent()

                        VStack(alignment: .leading, spacing: 4) {
                            Text(card.title)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(phaseColor)
                            Text(card.body)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .lineSpacing(2)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
            }
        }
    }

    // MARK: - Quote Footer

    private var quoteFooter: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(phaseColor.opacity(0.05))
            VStack(spacing: 8) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 22))
                    .foregroundStyle(phaseColor.opacity(0.5))
                Text(String(localized: "muster.footer.quote", defaultValue: "Dein Körper spricht zu dir. Diese Einblicke basieren ausschließlich auf deinen eigenen Einträgen — kein Algorithmus, keine Hochrechnung."))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .italic()
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
        }
    }

    // MARK: - Symptom Icon & Content

    private var symptomSymbol: String {
        switch pattern.symptom {
        case .cramps:           return "bolt.heart.fill"
        case .bloating:         return "water.waves"
        case .headache:         return "brain.head.profile"
        case .backPain:         return "figure.walk"
        case .breastTenderness: return "heart.fill"
        case .fatigue:          return "moon.zzz.fill"
        case .acne:             return "face.dashed"
        case .nausea:           return "waveform.path.ecg"
        }
    }

    private var contextText: String {
        switch pattern.symptom {
        case .cramps:
            return String(localized: "muster.context.cramps", defaultValue: "Krämpfe entstehen durch Prostaglandine, die die Gebärmutter zur Kontraktion anregen. Sie treten meist kurz vor oder zu Beginn der Periode auf.")
        case .bloating:
            return String(localized: "muster.context.bloating", defaultValue: "Wassereinlagerungen können durch Progesteron-Schwankungen ausgelöst werden. Sie sind physiologisch normal und kein Zeichen einer Gewichtszunahme.")
        case .headache:
            return String(localized: "muster.context.headache", defaultValue: "Kopfschmerzen rund um den Eisprung oder vor der Periode können mit dem Abfall der Östrogenwerte zusammenhängen.")
        case .backPain:
            return String(localized: "muster.context.backPain", defaultValue: "Rückenschmerzen während der Periode können durch Prostaglandine verursacht werden, die sich auf die umliegenden Muskeln auswirken.")
        case .breastTenderness:
            return String(localized: "muster.context.breastTenderness", defaultValue: "Brustspannen tritt häufig in der Lutealphase auf, wenn Progesteron und Östrogen erhöht sind. Es klingt meist mit Einsetzen der Periode ab.")
        case .fatigue:
            return String(localized: "muster.context.fatigue", defaultValue: "Müdigkeit ist besonders in der Menstruations- und der späten Lutealphase häufig. Eisenmangel durch die Periode kann ein Faktor sein.")
        case .acne:
            return String(localized: "muster.context.acne", defaultValue: "Hormonelle Schwankungen — besonders erhöhtes Progesteron — können die Talgproduktion steigern und Ausbrüche begünstigen.")
        case .nausea:
            return String(localized: "muster.context.nausea", defaultValue: "Übelkeit kann mit starken Östrogen-Schwankungen rund um den Eisprung oder mit Prostaglandinen zu Beginn der Periode zusammenhängen.")
        }
    }

    private struct TipCard {
        let icon: String
        let iconColor: Color
        let title: String
        let body: String
    }

    private var tipCards: [TipCard] {
        switch pattern.symptom {
        case .cramps:
            return [
                TipCard(icon: "flame.fill", iconColor: .orange,
                        title: String(localized: "muster.tip.cramps.1.title", defaultValue: "Wärme hilft"),
                        body: String(localized: "muster.tip.cramps.1.body", defaultValue: "Wärmflasche oder warmes Bad entspannt die Gebärmuttermuskulatur und lindert die Krämpfe spürbar.")),
                TipCard(icon: "figure.yoga", iconColor: Color(red: 0.18, green: 0.61, blue: 0.44),
                        title: String(localized: "muster.tip.cramps.2.title", defaultValue: "Sanfte Bewegung"),
                        body: String(localized: "muster.tip.cramps.2.body", defaultValue: "Leichte Bewegung wie Yoga oder Spazierengehen setzt Endorphine frei, die natürliche Schmerzlinder sind."))
            ]
        case .bloating:
            return [
                TipCard(icon: "leaf.fill", iconColor: Color(red: 0.18, green: 0.61, blue: 0.44),
                        title: String(localized: "muster.tip.bloating.1.title", defaultValue: "Ernährung anpassen"),
                        body: String(localized: "muster.tip.bloating.1.body", defaultValue: "Salzarme, kaliumreiche Lebensmittel wie Bananen und Spinat können Wassereinlagerungen reduzieren.")),
                TipCard(icon: "drop.fill", iconColor: .blue,
                        title: String(localized: "muster.tip.bloating.2.title", defaultValue: "Viel Wasser"),
                        body: String(localized: "muster.tip.bloating.2.body", defaultValue: "Ausreichend Wasser trinken unterstützt den Abtransport von eingelagertem Wasser im Gewebe."))
            ]
        case .headache:
            return [
                TipCard(icon: "cup.and.saucer.fill", iconColor: Color(red: 0.18, green: 0.61, blue: 0.44),
                        title: String(localized: "muster.tip.headache.1.title", defaultValue: "Magnesium & Kräutertee"),
                        body: String(localized: "muster.tip.headache.1.body", defaultValue: "Pfefferminze und Magnesium können helfen, die Gefäße zu entspannen und Spannungskopfschmerzen zu lindern.")),
                TipCard(icon: "figure.walk", iconColor: .orange,
                        title: String(localized: "muster.tip.headache.2.title", defaultValue: "Sanfte Bewegung"),
                        body: String(localized: "muster.tip.headache.2.body", defaultValue: "Koffein-Konsum in dieser Phase gleichmäßig halten oder reduzieren — starke Schwankungen verstärken den Schmerz."))
            ]
        case .backPain:
            return [
                TipCard(icon: "figure.stretching", iconColor: Color(red: 0.18, green: 0.61, blue: 0.44),
                        title: String(localized: "muster.tip.backPain.1.title", defaultValue: "Dehnübungen"),
                        body: String(localized: "muster.tip.backPain.1.body", defaultValue: "Sanfte Dehnübungen für den Lendenbereich können Linderung bringen und die Muskulatur lockern.")),
                TipCard(icon: "flame.fill", iconColor: .orange,
                        title: String(localized: "muster.tip.backPain.2.title", defaultValue: "Wärme im Rücken"),
                        body: String(localized: "muster.tip.backPain.2.body", defaultValue: "Wärme im unteren Rückenbereich entspannt die Muskulatur und lindert Prostaglandin-bedingte Schmerzen."))
            ]
        case .breastTenderness:
            return [
                TipCard(icon: "tshirt.fill", iconColor: phaseColor,
                        title: String(localized: "muster.tip.breastTenderness.1.title", defaultValue: "Supportive Wäsche"),
                        body: String(localized: "muster.tip.breastTenderness.1.body", defaultValue: "Gut sitzende, supportive Wäsche — besonders beim Training — reduziert Bewegungsschmerzen spürbar.")),
                TipCard(icon: "xmark.circle.fill", iconColor: .red.opacity(0.8),
                        title: String(localized: "muster.tip.breastTenderness.2.title", defaultValue: "Koffein reduzieren"),
                        body: String(localized: "muster.tip.breastTenderness.2.body", defaultValue: "Koffein und Alkohol können Brustspannen in der Lutealphase verstärken — Reduktion hilft vielen."))
            ]
        case .fatigue:
            return [
                TipCard(icon: "fork.knife", iconColor: .orange,
                        title: String(localized: "muster.tip.fatigue.1.title", defaultValue: "Eisenreich essen"),
                        body: String(localized: "muster.tip.fatigue.1.body", defaultValue: "Eisenreiche Mahlzeiten nach der Periode helfen den Verlust durch Menstruationsblutung auszugleichen.")),
                TipCard(icon: "bed.double.fill", iconColor: phaseColor,
                        title: String(localized: "muster.tip.fatigue.2.title", defaultValue: "Intensität reduzieren"),
                        body: String(localized: "muster.tip.fatigue.2.body", defaultValue: "Training-Intensität in dieser Phase bewusst senken — das ist kein Rückschritt, sondern kluge Regeneration."))
            ]
        case .acne:
            return [
                TipCard(icon: "sparkles", iconColor: phaseColor,
                        title: String(localized: "muster.tip.acne.1.title", defaultValue: "Routine konstant halten"),
                        body: String(localized: "muster.tip.acne.1.body", defaultValue: "Reinigungsroutine konstant halten — zu häufiges Reinigen reizt die Haut und kann Ausbrüche verstärken.")),
                TipCard(icon: "leaf.fill", iconColor: Color(red: 0.18, green: 0.61, blue: 0.44),
                        title: String(localized: "muster.tip.acne.2.title", defaultValue: "Zuckerarme Ernährung"),
                        body: String(localized: "muster.tip.acne.2.body", defaultValue: "Zuckerarme Ernährung kann hormonelle Ausbrüche in der Lutealphase abmildern."))
            ]
        case .nausea:
            return [
                TipCard(icon: "clock.fill", iconColor: .orange,
                        title: String(localized: "muster.tip.nausea.1.title", defaultValue: "Kleine Mahlzeiten"),
                        body: String(localized: "muster.tip.nausea.1.body", defaultValue: "Kleine, regelmäßige Mahlzeiten statt großer Portionen reduzieren Übelkeit deutlich.")),
                TipCard(icon: "cup.and.saucer.fill", iconColor: Color(red: 0.18, green: 0.61, blue: 0.44),
                        title: String(localized: "muster.tip.nausea.2.title", defaultValue: "Ingwertee"),
                        body: String(localized: "muster.tip.nausea.2.body", defaultValue: "Ingwertee kann Übelkeit auf natürlichem Weg lindern und ist magenfreundlich."))
            ]
        }
    }
}

// MARK: - Helper Extension

private extension View {
    /// Fixe Breite für das Icon in der Empfehlungskarte
    func flexibleDetent() -> some View {
        self.frame(width: 40)
    }
}
