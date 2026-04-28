import SwiftUI

struct DesignPreviewColorsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var appeared = false
    @State private var selectedPhase: CyclePhase? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppDesign.Spacing.sectionSpacing) {
                    phasePaletteSection
                    gradientSection
                    systemPaletteSection
                }
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.vertical, AppDesign.Spacing.sectionSpacing)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle("Farben & Phasen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }.fontWeight(.semibold)
                }
            }
            .onAppear {
                withAnimation(AppDesign.Motion.smooth.delay(0.05)) { appeared = true }
            }
        }
        .sheet(item: $selectedPhase) { phase in
            PhaseColorDetailSheet(phase: phase)
        }
    }

    // MARK: - Phasen-Palette

    private var phasePaletteSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Phasen-Farben")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.05), value: appeared)

            VStack(spacing: 10) {
                ForEach(Array(CyclePhase.allCases.enumerated()), id: \.element) { index, phase in
                    Button { selectedPhase = phase } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                Circle()
                                    .fill(phase.surfaceGradient)
                                    .frame(width: 44, height: 44)
                                Image(systemName: phase.symbolName)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundStyle(.white)
                            }

                            VStack(alignment: .leading, spacing: 3) {
                                Text(phase.localizedName)
                                    .font(.appHeadline)
                                    .foregroundStyle(.primary)
                                Text(phase.trainingFocus)
                                    .font(.appCaption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }

                            Spacer()

                            // Accent + Secondary nebeneinander
                            HStack(spacing: 4) {
                                Circle()
                                    .fill(phase.accentColor)
                                    .frame(width: 18, height: 18)
                                Circle()
                                    .fill(phase.secondaryColor)
                                    .frame(width: 18, height: 18)
                            }

                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(14)
                        .background(phase.accentColor.opacity(0.07), in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                                .strokeBorder(phase.accentColor.opacity(0.18), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .opacity(appeared ? 1 : 0)
                    .offset(x: appeared ? 0 : -20)
                    .animation(AppDesign.Motion.smooth.delay(Double(index) * 0.07 + 0.1), value: appeared)
                }
            }
        }
    }

    // MARK: - Gradienten

    private var gradientSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("surfaceGradient")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.4), value: appeared)

            HStack(spacing: 10) {
                ForEach(CyclePhase.allCases) { phase in
                    ZStack(alignment: .bottom) {
                        RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                            .fill(phase.surfaceGradient)
                            .frame(height: 90)

                        Text(phase.shortName)
                            .font(.appCaption)
                            .foregroundStyle(.white)
                            .padding(.bottom, 8)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .opacity(appeared ? 1 : 0)
            .scaleEffect(appeared ? 1 : 0.96)
            .animation(AppDesign.Motion.smooth.delay(0.45), value: appeared)
        }
    }

    // MARK: - System-Palette

    private var systemPaletteSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("System-Palette")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.5), value: appeared)

            VStack(spacing: 0) {
                paletteRow("screenBackground", color: AppDesign.Palette.screenBackground, isFirst: true, isLast: false)
                Divider().padding(.leading, AppDesign.Spacing.cardPadding)
                paletteRow("cardBackground", color: AppDesign.Palette.cardBackground, isFirst: false, isLast: false)
                Divider().padding(.leading, AppDesign.Spacing.cardPadding)
                paletteRow("elevatedBackground", color: AppDesign.Palette.elevatedBackground, isFirst: false, isLast: true)
            }
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
            .opacity(appeared ? 1 : 0)
            .animation(AppDesign.Motion.smooth.delay(0.55), value: appeared)
        }
    }

    private func paletteRow(_ name: String, color: Color, isFirst: Bool, isLast: Bool) -> some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(color)
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.1), lineWidth: 1)
                )
                .frame(width: 40, height: 40)

            Text(name)
                .font(.system(size: 13, weight: .medium, design: .monospaced))

            Spacer()
        }
        .padding(.horizontal, AppDesign.Spacing.cardPadding)
        .padding(.vertical, 12)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text).font(.appTitle).padding(.bottom, 4)
    }
}

// MARK: - Sub-Sheet: Phasen-Detail

struct PhaseColorDetailSheet: View {
    let phase: CyclePhase
    @Environment(\.dismiss) private var dismiss
    @State private var appeared = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppDesign.Spacing.sectionSpacing) {
                    heroCard
                    colorValuesCard
                    energyCard
                }
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.vertical, AppDesign.Spacing.sectionSpacing)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle(phase.localizedName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zurück") { dismiss() }.fontWeight(.semibold)
                }
            }
            .onAppear { withAnimation(AppDesign.Motion.bouncy.delay(0.05)) { appeared = true } }
        }
    }

    private var heroCard: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: AppDesign.Radius.hero, style: .continuous)
                .fill(phase.surfaceGradient)
                .frame(maxWidth: .infinity)
                .frame(height: 200)

            // Deko-Kreise
            Circle()
                .fill(.white.opacity(0.12))
                .frame(width: 160, height: 160)
                .offset(x: 120, y: -80)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)

            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: phase.symbolName)
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(.white)
                Text(phase.localizedName)
                    .font(.appHero)
                    .foregroundStyle(.white)
            }
            .padding(28)
        }
        .scaleEffect(appeared ? 1 : 0.95)
        .opacity(appeared ? 1 : 0)
    }

    private var colorValuesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Farbwerte")
                .font(.appTitle)

            HStack(spacing: 12) {
                colorBox(label: "Accent", color: phase.accentColor)
                colorBox(label: "Secondary", color: phase.secondaryColor)
            }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 20)
        .animation(AppDesign.Motion.smooth.delay(0.15), value: appeared)
    }

    private var energyCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Training & Körper")
                .font(.appTitle)

            Text(phase.bodyImpact)
                .font(.appBody)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Text(phase.trainingFocus)
                .font(.appBody.weight(.semibold))
                .foregroundStyle(phase.accentColor)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(AppDesign.Spacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            phase.accentColor.opacity(0.07),
            in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
        )
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 20)
        .animation(AppDesign.Motion.smooth.delay(0.25), value: appeared)
    }

    private func colorBox(label: String, color: Color) -> some View {
        VStack(spacing: 8) {
            RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                .fill(color)
                .frame(height: 72)
            Text(label)
                .font(.appCaption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}
