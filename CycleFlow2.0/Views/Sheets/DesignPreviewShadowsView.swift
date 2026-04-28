import SwiftUI

struct DesignPreviewShadowsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var appeared = false
    @State private var elevation: CGFloat = 1.0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppDesign.Spacing.sectionSpacing) {
                    shadowLevelsSection
                    radiusSection
                    liveSliderSection
                    depthStackSection
                }
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.vertical, AppDesign.Spacing.sectionSpacing)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle("Schatten & Radius")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }.fontWeight(.semibold)
                }
            }
            .onAppear { withAnimation(AppDesign.Motion.smooth.delay(0.05)) { appeared = true } }
        }
    }

    // MARK: - Schatten-Stufen

    private var shadowLevelsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Schatten-Stufen")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.05), value: appeared)

            VStack(spacing: 20) {
                shadowCard(
                    title: "Kein Schatten",
                    subtitle: "Flache Elemente auf gleichem Level",
                    shadowColor: .clear,
                    shadowRadius: 0,
                    delay: 0.1
                )
                shadowCard(
                    title: "Shadow.card",
                    subtitle: "Subtile Erhebung — Standard-Karten",
                    shadowColor: AppDesign.Shadow.card.color,
                    shadowRadius: AppDesign.Shadow.card.radius,
                    delay: 0.18
                )
                shadowCard(
                    title: "Shadow.modal",
                    subtitle: "Starke Erhebung — Sheets, Modals",
                    shadowColor: AppDesign.Shadow.modal.color,
                    shadowRadius: AppDesign.Shadow.modal.radius,
                    delay: 0.26
                )
            }
        }
    }

    private func shadowCard(title: String, subtitle: String, shadowColor: Color, shadowRadius: CGFloat, delay: Double) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.appHeadline)
                Text(subtitle)
                    .font(.appCaption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(AppDesign.Spacing.cardPadding)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
        .shadow(color: shadowColor, radius: shadowRadius, x: 0, y: 4)
        .padding(.horizontal, 2)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 16)
        .animation(AppDesign.Motion.smooth.delay(delay), value: appeared)
    }

    // MARK: - Radius-Stufen

    private var radiusSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Radius-Stufen")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.35), value: appeared)

            let levels: [(String, CGFloat, String)] = [
                ("element", AppDesign.Radius.element, "Kleine Pills, Badges"),
                ("card",    AppDesign.Radius.card,    "Standard-Karten"),
                ("button",  AppDesign.Radius.button,  "Buttons"),
                ("hero",    AppDesign.Radius.hero,    "Hero-Flächen"),
            ]

            VStack(spacing: 0) {
                ForEach(Array(levels.enumerated()), id: \.offset) { index, level in
                    HStack(spacing: 16) {
                        RoundedRectangle(cornerRadius: level.1, style: .continuous)
                            .fill(CyclePhase.follicular.accentColor.opacity(0.2))
                            .frame(width: 48, height: 48)
                            .overlay(
                                RoundedRectangle(cornerRadius: level.1, style: .continuous)
                                    .strokeBorder(CyclePhase.follicular.accentColor.opacity(0.35), lineWidth: 1.5)
                            )

                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text("Radius.\(level.0)")
                                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                Text("= \(Int(level.1))pt")
                                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                            Text(level.2)
                                .font(.appCaption)
                                .foregroundStyle(.tertiary)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, AppDesign.Spacing.cardPadding)
                    .padding(.vertical, 12)

                    if index < levels.count - 1 {
                        Divider().padding(.leading, AppDesign.Spacing.cardPadding)
                    }
                }
            }
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
            .opacity(appeared ? 1 : 0)
            .animation(AppDesign.Motion.smooth.delay(0.4), value: appeared)
        }
    }

    // MARK: - Live Elevation Slider

    private var liveSliderSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Live-Schatten")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.55), value: appeared)

            VStack(spacing: 20) {
                ZStack {
                    RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                        .fill(AppDesign.Palette.cardBackground)
                        .frame(height: 100)
                        .shadow(
                            color: .black.opacity(elevation * 0.18),
                            radius: elevation * 24,
                            x: 0,
                            y: elevation * 8
                        )
                    Text("Elevation: \(String(format: "%.1f", elevation))")
                        .font(.appHeadline)
                        .foregroundStyle(.primary)
                }
                .padding(.horizontal, 8)
                .animation(AppDesign.Motion.smooth, value: elevation)

                Slider(value: $elevation, in: 0...1, step: 0.05)
                    .tint(CyclePhase.luteal.accentColor)
            }
            .padding(AppDesign.Spacing.cardPadding)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
            .opacity(appeared ? 1 : 0)
            .animation(AppDesign.Motion.smooth.delay(0.6), value: appeared)
        }
    }

    // MARK: - Tiefen-Stapel (3 Ebenen)

    private var depthStackSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Ebenen-Simulation")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.7), value: appeared)

            ZStack {
                // Hintergrund
                RoundedRectangle(cornerRadius: AppDesign.Radius.hero, style: .continuous)
                    .fill(AppDesign.Palette.screenBackground)
                    .frame(height: 200)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppDesign.Radius.hero, style: .continuous)
                            .strokeBorder(.separator, lineWidth: 1)
                    )

                // Karte
                RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                    .fill(AppDesign.Palette.cardBackground)
                    .frame(width: 220, height: 100)
                    .shadow(
                        color: AppDesign.Shadow.card.color,
                        radius: AppDesign.Shadow.card.radius,
                        x: AppDesign.Shadow.card.x,
                        y: AppDesign.Shadow.card.y
                    )
                    .overlay(
                        Text("card-Ebene")
                            .font(.appCaption)
                            .foregroundStyle(.secondary)
                    )

                // Modal oben
                RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                    .fill(CyclePhase.ovulation.accentColor.opacity(0.12))
                    .frame(width: 140, height: 56)
                    .shadow(
                        color: AppDesign.Shadow.modal.color,
                        radius: AppDesign.Shadow.modal.radius,
                        x: AppDesign.Shadow.modal.x,
                        y: AppDesign.Shadow.modal.y
                    )
                    .overlay(
                        Text("modal-Ebene")
                            .font(.appCaption.weight(.semibold))
                            .foregroundStyle(CyclePhase.ovulation.accentColor)
                    )
                    .offset(y: -20)
            }
            .opacity(appeared ? 1 : 0)
            .animation(AppDesign.Motion.smooth.delay(0.75), value: appeared)
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text).font(.appTitle).padding(.bottom, 4)
    }
}
