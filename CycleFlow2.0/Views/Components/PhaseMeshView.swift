import SwiftUI

/// Animated MeshGradient background that maps to the current cycle phase.
/// Used as the full-bleed backdrop inside TodayHeroView.
struct PhaseMeshView: View {
    let phase: CyclePhase
    let isInPowerWindow: Bool

    @State private var animate = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        MeshGradient(
            width: 3,
            height: 3,
            points: animate ? pointsB : pointsA,
            colors: meshColors
        )
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 6.0).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
        .onChange(of: phase) {
            // Reset animation so colours cross-fade cleanly on phase change
            animate = false
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 6.0).repeatForever(autoreverses: true)) {
                animate = true
            }
        }
    }

    // MARK: - Mesh control points

    /// Resting configuration — centre point pulled toward top-left.
    private let pointsA: [SIMD2<Float>] = [
        [0.00, 0.00], [0.50, 0.00], [1.00, 0.00],
        [0.00, 0.50], [0.40, 0.42], [1.00, 0.50],
        [0.00, 1.00], [0.50, 1.00], [1.00, 1.00],
    ]

    /// Animated configuration — centre point drifts toward bottom-right.
    private let pointsB: [SIMD2<Float>] = [
        [0.00, 0.00], [0.50, 0.00], [1.00, 0.00],
        [0.00, 0.50], [0.62, 0.58], [1.00, 0.50],
        [0.00, 1.00], [0.50, 1.00], [1.00, 1.00],
    ]

    // MARK: - Colours

    private var meshColors: [Color] {
        let accent    = phase.accentColor
        let secondary = phase.secondaryColor

        // Power window: warm golden shimmer in the top-right corner
        let topRight: Color = isInPowerWindow
            ? Color(red: 1.0, green: 0.80, blue: 0.30).opacity(0.75)
            : accent.opacity(0.70)

        return [
            accent,                accent.opacity(0.72),     topRight,
            accent.opacity(0.88),  secondary.opacity(0.52),  accent.opacity(0.42),
            secondary,             secondary.opacity(0.68),  accent.opacity(0.32),
        ]
    }
}

#Preview {
    PhaseMeshView(phase: .ovulation, isInPowerWindow: true)
        .frame(height: 305)
        .clipShape(
            UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: 36,
                bottomTrailingRadius: 36,
                topTrailingRadius: 0,
                style: .continuous
            )
        )
}
