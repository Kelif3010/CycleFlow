import SwiftUI

// Einstiegspunkt – Navigation zu allen Design-Kapiteln
struct DesignPreviewSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var showTypography = false
    @State private var showColors = false
    @State private var showAnimations = false
    @State private var showComponents = false
    @State private var showShadows = false

    private let chapters: [(String, String, Color, AnyView)] = []

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    heroBanner
                        .padding(.bottom, 28)

                    VStack(spacing: 12) {
                        chapterRow(
                            icon: "textformat.size",
                            title: "Schriften",
                            subtitle: "Hero, Title, Headline, Body, Caption",
                            color: .blue
                        ) { showTypography = true }

                        chapterRow(
                            icon: "paintpalette.fill",
                            title: "Farben & Phasen",
                            subtitle: "System-Palette + alle 4 Zyklusphasen",
                            color: CyclePhase.ovulation.accentColor
                        ) { showColors = true }

                        chapterRow(
                            icon: "arrow.triangle.2.circlepath",
                            title: "Animationen",
                            subtitle: "smooth · snappy · bouncy · entrance",
                            color: .orange
                        ) { showAnimations = true }

                        chapterRow(
                            icon: "square.stack.3d.up.fill",
                            title: "Komponenten",
                            subtitle: "Karten, Buttons, Badges, Pills",
                            color: CyclePhase.follicular.accentColor
                        ) { showComponents = true }

                        chapterRow(
                            icon: "shadow",
                            title: "Schatten & Radius",
                            subtitle: "card · modal · Radius-Stufen",
                            color: CyclePhase.luteal.accentColor
                        ) { showShadows = true }
                    }
                    .padding(.horizontal, AppDesign.Spacing.screenPadding)
                }
                .padding(.bottom, 40)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle("Design Preview")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .sheet(isPresented: $showTypography)  { DesignPreviewTypographyView() }
        .sheet(isPresented: $showColors)      { DesignPreviewColorsView() }
        .sheet(isPresented: $showAnimations)  { DesignPreviewAnimationsView() }
        .sheet(isPresented: $showComponents)  { DesignPreviewComponentsView() }
        .sheet(isPresented: $showShadows)     { DesignPreviewShadowsView() }
    }

    // MARK: - Hero

    private var heroBanner: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(
                colors: [
                    CyclePhase.menstruation.accentColor,
                    CyclePhase.follicular.accentColor,
                    CyclePhase.ovulation.accentColor,
                    CyclePhase.luteal.accentColor,
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(maxWidth: .infinity)
            .frame(height: 180)
            .overlay(.black.opacity(0.18))

            VStack(alignment: .leading, spacing: 6) {
                Text("AppDesign")
                    .font(.appHero)
                    .foregroundStyle(.white)
                Text("Alle Design-Tokens live ausprobieren")
                    .font(.appBody)
                    .foregroundStyle(.white.opacity(0.82))
            }
            .padding(24)
        }
        .clipShape(RoundedRectangle(cornerRadius: AppDesign.Radius.hero, style: .continuous))
        .padding(.horizontal, AppDesign.Spacing.screenPadding)
        .padding(.top, 16)
    }

    // MARK: - Kapitel-Zeile

    private func chapterRow(
        icon: String,
        title: String,
        subtitle: String,
        color: Color,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 16) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(color.opacity(0.15))
                        .frame(width: 48, height: 48)
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(color)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.appHeadline)
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.appCaption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
