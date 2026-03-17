import SwiftUI

struct AnimatedPhaseBackground: View {
    let phase: CyclePhase

    @State private var animate = false

    var body: some View {
        ZStack {
            phase.surfaceGradient
                .ignoresSafeArea()

            Circle()
                .fill(.white.opacity(0.15))
                .frame(width: 260, height: 260)
                .blur(radius: 12)
                .offset(x: animate ? 130 : 70, y: animate ? -250 : -180)

            Circle()
                .fill(.white.opacity(0.1))
                .frame(width: 220, height: 220)
                .blur(radius: 16)
                .offset(x: animate ? -160 : -110, y: animate ? 280 : 210)

            Circle()
                .fill(phase.accentColor.opacity(0.16))
                .frame(width: 180, height: 180)
                .blur(radius: 18)
                .offset(x: animate ? 120 : 40, y: animate ? 240 : 170)
        }
        .animation(.easeInOut(duration: 5).repeatForever(autoreverses: true), value: animate)
        .onAppear {
            animate = true
        }
    }
}
