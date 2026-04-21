import SwiftUI

struct AnimatedPhaseBackground: View {
    let phase: CyclePhase

    @State private var animate = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            AppDesign.Palette.screenBackground
                .ignoresSafeArea()

            phase.surfaceGradient
                .opacity(0.26)
                .ignoresSafeArea()

            if !reduceMotion {
                Circle()
                    .fill(.white.opacity(0.08))
                    .frame(width: 260, height: 260)
                    .blur(radius: 12)
                    .offset(x: animate ? 130 : 70, y: animate ? -250 : -180)

                Circle()
                    .fill(.white.opacity(0.05))
                    .frame(width: 220, height: 220)
                    .blur(radius: 16)
                    .offset(x: animate ? -160 : -110, y: animate ? 280 : 210)

                Circle()
                    .fill(phase.accentColor.opacity(0.16))
                    .frame(width: 180, height: 180)
                    .blur(radius: 18)
                    .offset(x: animate ? 120 : 40, y: animate ? 240 : 170)
            }
        }
        .onAppear {
            triggerAnimation(source: "appear")
        }
        .onChange(of: phase) { _, _ in
            triggerAnimation(source: "phaseChange")
        }
    }

    private func triggerAnimation(source: String) {
        guard !reduceMotion else { return }
        PredictionDebug.counter("AnimatedPhaseBackground.\(source)")
        animate = false
        withAnimation(AppDesign.Motion.smooth.speed(0.7)) {
            animate = true
        }
    }
}
