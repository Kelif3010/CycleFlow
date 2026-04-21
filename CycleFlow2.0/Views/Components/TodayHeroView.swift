import SwiftUI

struct PhaseMeshView: View {
    let phase: CyclePhase
    let isInPowerWindow: Bool
    @State private var animate = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var accentColor: Color {
        isInPowerWindow ? CyclePhase.ovulation.accentColor : phase.accentColor
    }

    private var secondaryColor: Color {
        isInPowerWindow ? CyclePhase.ovulation.secondaryColor : phase.secondaryColor
    }

    var body: some View {
        ZStack {
            accentColor
                .ignoresSafeArea()

            // Main Gradient Mesh
            LinearGradient(
                colors: [accentColor, secondaryColor],
                startPoint: animate ? .topLeading : .bottomTrailing,
                endPoint: animate ? .bottomTrailing : .topLeading
            )
            .ignoresSafeArea()

            // Floating Blobs
            Group {
                Circle()
                    .fill(secondaryColor.opacity(0.6))
                    .frame(width: 300, height: 300)
                    .blur(radius: 60)
                    .offset(x: animate ? 100 : -100, y: animate ? -200 : -150)

                Circle()
                    .fill(accentColor.opacity(0.4))
                    .frame(width: 250, height: 250)
                    .blur(radius: 50)
                    .offset(x: animate ? -150 : 120, y: animate ? 250 : 200)

                Circle()
                    .fill(.white.opacity(0.3))
                    .frame(width: 200, height: 200)
                    .blur(radius: 40)
                    .offset(x: animate ? 50 : 0, y: animate ? 0 : 50)
            }
        }
        .onAppear {
            triggerAnimation(source: "appear")
        }
        .onChange(of: phase) { _, _ in
            triggerAnimation(source: "phaseChange")
        }
        .onChange(of: isInPowerWindow) { _, _ in
            triggerAnimation(source: "powerWindowChange")
        }
    }

    private func triggerAnimation(source: String) {
        PredictionDebug.counter("PhaseMeshView.\(source)")
        guard !reduceMotion else {
            animate = true
            return
        }
        animate = false
        withAnimation(.easeInOut(duration: 1.8)) {
            animate = true
        }
    }
}

struct TodayHeroView: View {
    let phase: CyclePhase
    let cycleDay: Int
    let cycleLength: Int?
    let periodDuration: Int
    let isInPowerWindow: Bool

    @State private var isVisible = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var heroAccentColor: Color {
        isInPowerWindow ? CyclePhase.ovulation.accentColor : phase.accentColor
    }

    private var effectiveCycleLength: Int {
        guard let cycleLength else { return 28 }
        return max(cycleLength, 1)
    }

    private var ringProgress: CGFloat {
        let normalizedDay = max(CGFloat(cycleDay), 0)
        let rawProgress = normalizedDay / CGFloat(effectiveCycleLength)
        return min(rawProgress, 1)
    }

    private var safePeriodDuration: Int {
        max(periodDuration, 1)
    }

    private var predictedOvulationDay: Int {
        max(effectiveCycleLength - 14, safePeriodDuration + 1)
    }

    private var ovulationEndDay: Int {
        min(effectiveCycleLength, predictedOvulationDay + 2)
    }

    private var nextPhase: CyclePhase {
        switch phase {
        case .menstruation:
            .follicular
        case .follicular:
            .ovulation
        case .ovulation:
            .luteal
        case .luteal:
            .menstruation
        }
    }

    private var daysUntilNextPhase: Int {
        switch phase {
        case .menstruation:
            return max((safePeriodDuration + 1) - cycleDay, 0)
        case .follicular:
            return max(predictedOvulationDay - cycleDay, 0)
        case .ovulation:
            return max((ovulationEndDay + 1) - cycleDay, 0)
        case .luteal:
            return max((effectiveCycleLength + 1) - cycleDay, 0)
        }
    }

    private var nextPhaseDate: Date {
        Calendar.current.date(byAdding: .day, value: daysUntilNextPhase, to: .now) ?? .now
    }

    private var nextPhaseDateText: String {
        nextPhaseDate.formatted(.dateTime.day().month(.abbreviated))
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

    private var currentPhaseSpan: (start: Int, end: Int) {
        switch phase {
        case .menstruation:
            return (1, safePeriodDuration)
        case .follicular:
            return (safePeriodDuration + 1, max(predictedOvulationDay - 1, safePeriodDuration + 1))
        case .ovulation:
            return (predictedOvulationDay, ovulationEndDay)
        case .luteal:
            return (ovulationEndDay + 1, effectiveCycleLength)
        }
    }

    private var nextPhaseProgress: CGFloat {
        let span = currentPhaseSpan
        let phaseLength = max(span.end - span.start + 1, 1)
        let elapsed = max(min(cycleDay, span.end) - span.start + 1, 0)
        return min(max(CGFloat(elapsed) / CGFloat(phaseLength), 0.05), 1)
    }

    private var nextPhaseSymbol: String {
        switch nextPhase {
        case .menstruation:
            return "drop.fill"
        case .follicular:
            return "sprout.fill"
        case .ovulation:
            return "flare.fill"
        case .luteal:
            return "moon.fill"
        }
    }

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Background Mesh
            PhaseMeshView(phase: phase, isInPowerWindow: isInPowerWindow)
                .clipShape(RoundedRectangle(cornerRadius: 40, style: .continuous))
                .shadow(color: heroAccentColor.opacity(0.3), radius: 20, x: 0, y: 15)

            // Content Overlay
            VStack(alignment: .leading, spacing: 0) {
                
                // Top Info Bar
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(phase.localizedName)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.85))
                            .textCase(.uppercase)
                            .tracking(1.2)

                        if isInPowerWindow {
                            Label(
                                String(localized: "today.hero.powerWindow.badge", defaultValue: "Power Window"),
                                systemImage: "bolt.fill"
                            )
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(heroAccentColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(.white.opacity(0.92), in: Capsule())
                        }
                        
                        Text(String(localized: "today.title"))
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        
                        Text(String(localized: "today.subtitle"))
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .foregroundStyle(.white.opacity(0.85))
                    }
                    
                    Spacer()
                    
                    // Cycle Day Circle
                    ZStack {
                        Circle()
                            .stroke(.white.opacity(0.2), lineWidth: 4)
                            .frame(width: 64, height: 64)
                        
                        Circle()
                            .trim(from: 0, to: ringProgress)
                            .stroke(.white, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .frame(width: 64, height: 64)
                            .rotationEffect(.degrees(-90))
                        
                        VStack(spacing: -2) {
                            Text("\(cycleDay)")
                                .font(.system(size: 21, weight: .bold, design: .rounded))
                            Text(String(localized: "today.day.short", defaultValue: "Tag"))
                                .font(.caption2).fontWeight(.bold).fontDesign(.rounded)
                                .textCase(.uppercase)
                        }
                        .foregroundStyle(.white)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(String(format: String(localized: "calendar.detail.cycleDay"), locale: .current, cycleDay))
                }
                .padding(.horizontal, 28)
                .padding(.top, 24)

                Spacer(minLength: 22)

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(String(localized: "today.hero.nextPhase", defaultValue: "Nächste Phase"))
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .textCase(.uppercase)
                            .tracking(0.8)

                        Spacer()

                        Text(nextPhaseDaysText)
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.white.opacity(0.86))

                    Capsule()
                        .fill(.white.opacity(0.22))
                        .frame(height: 8)
                        .overlay(alignment: .leading) {
                            GeometryReader { geometry in
                                Capsule()
                                    .fill(.white)
                                    .frame(
                                        width: max(1, geometry.size.width * nextPhaseProgress),
                                        height: 8
                                    )
                            }
                        }

                    HStack(alignment: .center) {
                        HStack(spacing: 8) {
                            Image(systemName: nextPhaseSymbol)
                                .font(.system(size: 14, weight: .bold))
                            Text(nextPhase.localizedName)
                                .font(.system(size: 16, weight: .semibold, design: .rounded))
                        }
                        .foregroundStyle(.white)

                        Spacer()

                        Text(nextPhaseDateText)
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.92))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(18)
                .glassStyle(cornerRadius: 28)
                .padding(.horizontal, 20)
                .padding(.bottom, 18)
                .offset(y: isVisible ? 0 : 20)
                .opacity(isVisible ? 1 : 0)
            }
        }
        .frame(minHeight: 384)
        .onAppear {
            if reduceMotion {
                isVisible = true
            } else {
                withAnimation(.spring(duration: 0.8, bounce: 0.4).delay(0.2)) {
                    isVisible = true
                }
            }
        }
    }
}

#Preview {
    TodayHeroView(
        phase: .follicular,
        cycleDay: 12,
        cycleLength: 29,
        periodDuration: 5,
        isInPowerWindow: true,
    )
    .padding()
}
