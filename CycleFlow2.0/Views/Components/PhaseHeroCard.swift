import SwiftUI

struct PhaseHeroCard: View {
    let phase: CyclePhase
    let cycleDay: Int
    let summary: String

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 34, style: .continuous)
                .fill(phase.surfaceGradient)
                .overlay(alignment: .topTrailing) {
                    Text(String(format: String(localized: "calendar.detail.cycleDay"), locale: .current, cycleDay))
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(.white.opacity(0.18), in: Capsule())
                        .padding(24)
                }
                .overlay {
                    ZStack {
                        Circle()
                            .fill(.white.opacity(0.16))
                            .frame(width: 220, height: 220)
                            .offset(x: 110, y: -80)
                        Circle()
                            .fill(.white.opacity(0.12))
                            .frame(width: 120, height: 120)
                            .offset(x: -130, y: -70)
                        Image(systemName: phase.symbolName)
                            .font(.system(size: 82, weight: .bold))
                            .foregroundStyle(.white.opacity(0.18))
                            .offset(x: 108, y: -16)
                    }
                }

            VStack(alignment: .leading, spacing: 16) {
                Text(phase.localizedName)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(summary)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.white.opacity(0.92))

                Spacer(minLength: 0)

                VStack(alignment: .leading, spacing: 8) {
                    Text(String(localized: "today.gymTip"))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.white.opacity(0.78))
                        .textCase(.uppercase)
                    Text(phase.gymTip)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.96))
                }
                .padding(14)
                .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(.white.opacity(0.22), lineWidth: 1)
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
            .padding(.top, 56)
        }
        .frame(minHeight: 340)
    }
}
