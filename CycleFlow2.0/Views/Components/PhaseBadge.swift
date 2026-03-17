import SwiftUI

struct PhaseBadge: View {
    let phase: CyclePhase

    var body: some View {
        Label(phase.localizedName, systemImage: phase.symbolName)
            .font(.caption.weight(.semibold))
            .foregroundStyle(phase.accentColor)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(phase.secondaryColor, in: Capsule())
    }
}
