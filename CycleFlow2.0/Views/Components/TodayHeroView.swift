import SwiftUI

// MARK: - Aura View (ersetzt den Fitness-Ring)

private struct AuraView: View {
    let phase: CyclePhase
    let progress: CGFloat  // 0–1, Fortschritt durch den Zyklus

    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            // Primärer Aura-Blob — wächst leicht mit dem Zyklusfortschritt
            Ellipse()
                .fill(phase.accentColor.opacity(0.38))
                .frame(width: 220 + progress * 50, height: 190 + progress * 30)
                .blur(radius: 58)
                .scaleEffect(pulse ? 1.07 : 0.94)
                .offset(x: 55, y: -25)

            // Sekundärer Blob für Tiefe
            Circle()
                .fill(phase.secondaryColor.opacity(0.32))
                .frame(width: 170, height: 170)
                .blur(radius: 50)
                .scaleEffect(pulse ? 0.91 : 1.09)
                .offset(x: -55, y: 35)
        }
        .allowsHitTesting(false)
        .onAppear {
            guard !reduceMotion else { pulse = true; return }
            withAnimation(.easeInOut(duration: 4.2).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
    }
}

// MARK: - Today Hero View

struct TodayHeroView: View {
    let phase: CyclePhase
    let cycleDay: Int
    let cycleLength: Int?
    let periodDuration: Int
    let isInPowerWindow: Bool
    var focusLabel: String? = nil  // z.B. "Push", "Moderat", "Recovery"

    @State private var isVisible = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Fließender Mesh-Hintergrund
            PhaseMeshView(phase: phase, isInPowerWindow: isInPowerWindow)

            // Organische Aura-Animation
            AuraView(phase: phase, progress: cycleProgress)

            // Inhalte
            VStack(alignment: .leading, spacing: 0) {

                // Oben: Mini-Phaseninfo + Nächste-Phase-Countdown
                HStack(alignment: .firstTextBaseline) {
                    Text(phase.localizedName.uppercased())
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .tracking(1.8)
                        .foregroundStyle(.white.opacity(0.68))

                    Spacer()

                    if daysUntilNextPhase > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: nextPhaseSymbol)
                                .font(.system(size: 10, weight: .bold))
                            Text("\(nextPhase.localizedName) · \(nextPhaseDaysText)")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                        }
                        .foregroundStyle(.white.opacity(0.58))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 18)

                Spacer(minLength: 20)

                // Hauptbereich: Fokus-Pill + großer Tag + Satz
                VStack(alignment: .leading, spacing: 12) {
                    if let focusLabel {
                        Text(focusLabel.uppercased())
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .tracking(1.6)
                            .foregroundStyle(.white.opacity(0.92))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(.white.opacity(0.18), in: Capsule())
                            .opacity(isVisible ? 1 : 0)
                    }

                    Text(cycleDayHeadline)
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .opacity(isVisible ? 1 : 0)
                        .offset(y: isVisible ? 0 : (reduceMotion ? 0 : 18))

                    Text(personalizedSentence)
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.80))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                        .opacity(isVisible ? 1 : 0)
                        .offset(y: isVisible ? 0 : (reduceMotion ? 0 : 10))
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 34)
            }
        }
        // Oben keine Rundung (fließt aus dem Screen), unten sanfte Ecken
        .clipShape(
            UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: 36,
                bottomTrailingRadius: 36,
                topTrailingRadius: 0,
                style: .continuous
            )
        )
        .frame(minHeight: 305)
        .onAppear {
            if reduceMotion {
                isVisible = true
            } else {
                withAnimation(.spring(duration: 0.65, bounce: 0.25).delay(0.1)) {
                    isVisible = true
                }
            }
        }
    }

    // MARK: - Berechnete Eigenschaften

    private var effectiveCycleLength: Int { max(cycleLength ?? 28, 1) }
    private var safePeriodDuration: Int   { max(periodDuration, 1) }

    private var cycleProgress: CGFloat {
        min(CGFloat(cycleDay) / CGFloat(effectiveCycleLength), 1.0)
    }

    private var cycleDayHeadline: String {
        String(
            format: String(localized: "today.hero.dayLabel", defaultValue: "Tag %d."),
            locale: .current,
            cycleDay
        )
    }

    private var personalizedSentence: String {
        if isInPowerWindow {
            return String(localized: "today.hero.sentence.powerWindow", defaultValue: "Power Window – heute wirkt jede Einheit mehr.")
        }
        switch phase {
        case .menstruation:
            return String(localized: "today.hero.sentence.menstruation", defaultValue: "Sanftheit mit dir selbst ist heute echte Stärke.")
        case .follicular:
            return String(localized: "today.hero.sentence.follicular", defaultValue: "Deine Energie steigt – ein guter Tag für neue Impulse.")
        case .ovulation:
            return String(localized: "today.hero.sentence.ovulation", defaultValue: "Dein Körper ist auf Leistung ausgerichtet.")
        case .luteal:
            return String(localized: "today.hero.sentence.luteal", defaultValue: "Heute zählt Konstanz mehr als Intensität.")
        }
    }

    // MARK: - Nächste Phase

    private var predictedOvulationDay: Int { max(effectiveCycleLength - 14, safePeriodDuration + 1) }
    private var ovulationEndDay: Int       { min(effectiveCycleLength, predictedOvulationDay + 2) }

    private var nextPhase: CyclePhase {
        switch phase {
        case .menstruation: .follicular
        case .follicular:   .ovulation
        case .ovulation:    .luteal
        case .luteal:       .menstruation
        }
    }

    private var daysUntilNextPhase: Int {
        switch phase {
        case .menstruation: max((safePeriodDuration + 1) - cycleDay, 0)
        case .follicular:   max(predictedOvulationDay - cycleDay, 0)
        case .ovulation:    max((ovulationEndDay + 1) - cycleDay, 0)
        case .luteal:       max((effectiveCycleLength + 1) - cycleDay, 0)
        }
    }

    private var nextPhaseDaysText: String {
        if daysUntilNextPhase == 0 {
            return String(localized: "today.hero.nextPhase.today", defaultValue: "Heute")
        }
        if daysUntilNextPhase == 1 {
            return String(localized: "today.hero.nextPhase.inOneDay", defaultValue: "In 1 Tag")
        }
        return String(
            format: String(localized: "today.hero.nextPhase.inDays", defaultValue: "In %d Tagen"),
            locale: .current,
            daysUntilNextPhase
        )
    }

    private var nextPhaseSymbol: String {
        switch nextPhase {
        case .menstruation: "drop.fill"
        case .follicular:   "sprout.fill"
        case .ovulation:    "flare.fill"
        case .luteal:       "moon.fill"
        }
    }
}

#Preview {
    TodayHeroView(
        phase: .ovulation,
        cycleDay: 14,
        cycleLength: 29,
        periodDuration: 5,
        isInPowerWindow: true,
        focusLabel: "Push"
    )
}
