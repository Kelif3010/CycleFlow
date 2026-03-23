import SwiftUI

struct PhaseMeshView: View {
    let phase: CyclePhase
    let isInPowerWindow: Bool
    @State private var animate = false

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
    let isInPowerWindow: Bool
    let summary: String
    let gymTip: String

    @State private var isVisible = false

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
                            .frame(width: 72, height: 72)
                        
                        Circle()
                            .trim(from: 0, to: ringProgress)
                            .stroke(.white, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .frame(width: 72, height: 72)
                            .rotationEffect(.degrees(-90))
                        
                        VStack(spacing: -2) {
                            Text("\(cycleDay)")
                                .font(.system(size: 24, weight: .bold, design: .rounded))
                            Text(String(localized: "today.day.short", defaultValue: "Tag"))
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .textCase(.uppercase)
                        }
                        .foregroundStyle(.white)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(String(format: String(localized: "calendar.detail.cycleDay"), locale: .current, cycleDay))
                }
                .padding(.horizontal, 28)
                .padding(.top, 32)

                Spacer(minLength: 40)

                // Message Area
                VStack(alignment: .leading, spacing: 12) {
                    Text(summary)
                        .font(.system(size: 20, weight: .medium, design: .rounded))
                        .foregroundStyle(.white)
                        .lineSpacing(4)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 28)
                .padding(.bottom, 28)

                // Gym Tip Glass Card
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "dumbbell.fill")
                            .font(.system(size: 14, weight: .bold))
                        Text(String(localized: "today.gymTip"))
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .textCase(.uppercase)
                            .tracking(0.5)
                    }
                    .foregroundStyle(.white.opacity(0.9))

                    Text(gymTip)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(3)
                        .minimumScaleFactor(0.9)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .glassStyle(cornerRadius: 28)
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
                .offset(y: isVisible ? 0 : 20)
                .opacity(isVisible ? 1 : 0)
            }
        }
        .frame(minHeight: 440)
        .onAppear {
            withAnimation(.spring(duration: 0.8, bounce: 0.4).delay(0.2)) {
                isVisible = true
            }
        }
    }
}

#Preview {
    TodayHeroView(
        phase: .follicular,
        cycleDay: 12,
        cycleLength: 29,
        isInPowerWindow: true,
        summary: "Deine Energie steigt spürbar an. Nutze dieses Fenster für intensives Krafttraining.",
        gymTip: "Fokus auf Grundübungen wie Kniebeugen und Kreuzheben. Du bist heute besonders belastbar."
    )
    .padding()
}
