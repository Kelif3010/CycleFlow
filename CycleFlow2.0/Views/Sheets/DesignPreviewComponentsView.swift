import SwiftUI

struct DesignPreviewComponentsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var appeared = false
    @State private var selectedCard: DemoCard? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppDesign.Spacing.sectionSpacing) {
                    phaseCardsSection
                    pillsSection
                    iconsRowSection
                    progressSection
                    statsRowSection
                }
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.vertical, AppDesign.Spacing.sectionSpacing)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle("Komponenten")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }.fontWeight(.semibold)
                }
            }
            .onAppear { withAnimation(AppDesign.Motion.smooth.delay(0.05)) { appeared = true } }
        }
        .sheet(item: $selectedCard) { card in
            DemoCardDetailSheet(card: card)
        }
    }

    // MARK: - Phase-Karten (tippbar → Sub-Sheet)

    private var phaseCardsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Phase-Karten — antippen")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.05), value: appeared)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Array(CyclePhase.allCases.enumerated()), id: \.element) { index, phase in
                        Button { selectedCard = DemoCard(phase: phase) } label: {
                            phaseCard(phase: phase)
                        }
                        .buttonStyle(.plain)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 20)
                        .animation(AppDesign.Motion.bouncy.delay(Double(index) * 0.08 + 0.1), value: appeared)
                    }
                }
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.vertical, 6)
            }
            .padding(.horizontal, -AppDesign.Spacing.screenPadding)
        }
    }

    private func phaseCard(phase: CyclePhase) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack {
                Circle()
                    .fill(phase.surfaceGradient)
                    .frame(width: 56, height: 56)
                Image(systemName: phase.symbolName)
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(phase.localizedName)
                    .font(.appHeadline)
                    .foregroundStyle(.primary)
                Text(phase.shortName)
                    .font(.appCaption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 4) {
                energyDot(filled: true, color: phase.accentColor)
                energyDot(filled: true, color: phase.accentColor)
                energyDot(filled: phase != .menstruation && phase != .luteal, color: phase.accentColor)
                energyDot(filled: phase == .ovulation, color: phase.accentColor)
            }
        }
        .padding(16)
        .frame(width: 150)
        .background(
            phase.accentColor.opacity(0.09),
            in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                .strokeBorder(phase.accentColor.opacity(0.2), lineWidth: 1)
        )
    }

    private func energyDot(filled: Bool, color: Color) -> some View {
        Circle()
            .fill(filled ? color : color.opacity(0.2))
            .frame(width: 8, height: 8)
    }

    // MARK: - Pills & Badges

    private var pillsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Pills & Badges")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.35), value: appeared)

            VStack(spacing: 10) {
                // Phasen-Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(CyclePhase.allCases) { phase in
                            HStack(spacing: 5) {
                                Image(systemName: phase.symbolName)
                                    .font(.system(size: 11, weight: .bold))
                                Text(phase.localizedName)
                                    .font(.appCaption)
                            }
                            .foregroundStyle(phase.accentColor)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(phase.accentColor.opacity(0.12), in: Capsule())
                        }
                    }
                    .padding(.horizontal, AppDesign.Spacing.screenPadding)
                }
                .padding(.horizontal, -AppDesign.Spacing.screenPadding)

                // Zahl-Badges
                HStack(spacing: 12) {
                    ForEach([("14", "Zyklustag", Color.blue), ("28", "Länge", CyclePhase.ovulation.accentColor), ("5", "Periode", CyclePhase.menstruation.accentColor)], id: \.0) { num, label, color in
                        VStack(spacing: 4) {
                            Text(num)
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .foregroundStyle(color)
                            Text(label)
                                .font(.appCaption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
                    }
                }
            }
            .opacity(appeared ? 1 : 0)
            .animation(AppDesign.Motion.smooth.delay(0.4), value: appeared)
        }
    }

    // MARK: - Icon-Grid

    private var iconsRowSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Icon-Stile")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.5), value: appeared)

            let icons: [(String, Color)] = [
                ("flame.fill", CyclePhase.menstruation.accentColor),
                ("bolt.fill", CyclePhase.follicular.accentColor),
                ("sparkles", CyclePhase.ovulation.accentColor),
                ("moon.stars.fill", CyclePhase.luteal.accentColor),
                ("heart.fill", .pink),
                ("chart.bar.fill", .purple),
            ]

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                ForEach(Array(icons.enumerated()), id: \.offset) { index, item in
                    VStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(item.1.opacity(0.12))
                                .frame(width: 56, height: 56)
                            Image(systemName: item.0)
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundStyle(item.1)
                        }
                        Text(item.0)
                            .font(.system(size: 9, weight: .medium, design: .monospaced))
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
                }
            }
            .opacity(appeared ? 1 : 0)
            .animation(AppDesign.Motion.smooth.delay(0.55), value: appeared)
        }
    }

    // MARK: - Fortschrittsbalken

    private var progressSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Fortschritts-Elemente")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.65), value: appeared)

            VStack(spacing: 14) {
                ForEach(Array(CyclePhase.allCases.enumerated()), id: \.element) { index, phase in
                    let progress = [0.35, 0.62, 0.88, 0.5][index]
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(phase.localizedName)
                                .font(.appCaption.weight(.semibold))
                            Spacer()
                            Text("\(Int(progress * 100))%")
                                .font(.appCaption)
                                .foregroundStyle(.secondary)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(phase.accentColor.opacity(0.12))
                                    .frame(height: 8)
                                Capsule()
                                    .fill(phase.surfaceGradient)
                                    .frame(width: appeared ? geo.size.width * progress : 0, height: 8)
                                    .animation(AppDesign.Motion.smooth.delay(Double(index) * 0.1 + 0.7), value: appeared)
                            }
                        }
                        .frame(height: 8)
                    }
                }
            }
            .padding(AppDesign.Spacing.cardPadding)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
            .opacity(appeared ? 1 : 0)
            .animation(AppDesign.Motion.smooth.delay(0.7), value: appeared)
        }
    }

    // MARK: - Stats-Zeile

    private var statsRowSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Stats-Grid")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.8), value: appeared)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach([
                    ("42", "Trainings", "dumbbell.fill", CyclePhase.follicular.accentColor),
                    ("6.2", "Ø Schlaf", "moon.fill", CyclePhase.luteal.accentColor),
                    ("63.4", "Gewicht kg", "scalemass.fill", CyclePhase.ovulation.accentColor),
                    ("87", "HRV Ø", "waveform.path.ecg", CyclePhase.menstruation.accentColor),
                ], id: \.0) { value, label, icon, color in
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: icon)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(color)
                        Text(value)
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        Text(label)
                            .font(.appCaption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
                }
            }
            .opacity(appeared ? 1 : 0)
            .animation(AppDesign.Motion.smooth.delay(0.85), value: appeared)
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text).font(.appTitle).padding(.bottom, 4)
    }
}

// MARK: - Sub-Sheet: Karten-Detail

struct DemoCard: Identifiable {
    let id = UUID()
    let phase: CyclePhase
}

struct DemoCardDetailSheet: View {
    let card: DemoCard
    @Environment(\.dismiss) private var dismiss
    @State private var appeared = false
    @State private var isBookmarked = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppDesign.Spacing.sectionSpacing) {
                    heroBlock
                    detailBlock
                    actionsBlock
                }
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.vertical, AppDesign.Spacing.sectionSpacing)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle(card.phase.localizedName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zurück") { dismiss() }.fontWeight(.semibold)
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        withAnimation(AppDesign.Motion.bouncy) { isBookmarked.toggle() }
                        AppDesign.Haptics.commit()
                    } label: {
                        Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                            .foregroundStyle(card.phase.accentColor)
                    }
                }
            }
            .onAppear { withAnimation(AppDesign.Motion.bouncy.delay(0.05)) { appeared = true } }
        }
    }

    private var heroBlock: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: AppDesign.Radius.hero, style: .continuous)
                .fill(card.phase.surfaceGradient)
                .frame(height: 220)
                .overlay(.black.opacity(0.1))

            Circle()
                .fill(.white.opacity(0.1))
                .frame(width: 200, height: 200)
                .offset(x: 100, y: -80)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)

            VStack(alignment: .leading, spacing: 10) {
                Image(systemName: card.phase.symbolName)
                    .font(.system(size: 40, weight: .bold))
                    .foregroundStyle(.white)
                Text(card.phase.localizedName)
                    .font(.appHero)
                    .foregroundStyle(.white)
                Text(card.phase.trainingFocus)
                    .font(.appBody)
                    .foregroundStyle(.white.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(28)
        }
        .scaleEffect(appeared ? 1 : 0.94)
        .opacity(appeared ? 1 : 0)
    }

    private var detailBlock: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Was passiert im Körper")
                .font(.appTitle)

            Text(card.phase.bodyImpact)
                .font(.appBody)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(AppDesign.Spacing.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            card.phase.accentColor.opacity(0.07),
            in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
        )
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 20)
        .animation(AppDesign.Motion.smooth.delay(0.18), value: appeared)
    }

    private var actionsBlock: some View {
        VStack(spacing: 10) {
            Button {
                AppDesign.Haptics.commit()
            } label: {
                Label("Training loggen", systemImage: "plus.circle.fill")
                    .font(.appHeadline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(card.phase.accentColor, in: RoundedRectangle(cornerRadius: AppDesign.Radius.button, style: .continuous))
            }
            .buttonStyle(.plain)

            Button {
                AppDesign.Haptics.selection()
            } label: {
                Label("Mehr erfahren", systemImage: "info.circle")
                    .font(.appHeadline)
                    .foregroundStyle(card.phase.accentColor)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(card.phase.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: AppDesign.Radius.button, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 20)
        .animation(AppDesign.Motion.smooth.delay(0.28), value: appeared)
    }
}
