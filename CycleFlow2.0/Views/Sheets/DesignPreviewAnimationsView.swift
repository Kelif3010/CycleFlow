import SwiftUI

struct DesignPreviewAnimationsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var appeared = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppDesign.Spacing.sectionSpacing) {
                    motionSection
                    entranceSection
                    transitionSection
                    springSection
                }
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.vertical, AppDesign.Spacing.sectionSpacing)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle("Animationen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }.fontWeight(.semibold)
                }
            }
            .onAppear { withAnimation(AppDesign.Motion.smooth.delay(0.05)) { appeared = true } }
        }
    }

    // MARK: - Motion.smooth / snappy / bouncy

    private var motionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("AppDesign.Motion — antippen")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.05), value: appeared)

            VStack(spacing: 10) {
                MotionDemoCard(
                    label: "smooth",
                    subtitle: "Tab-Wechsel, Screen-Einblenden",
                    color: .blue,
                    animation: AppDesign.Motion.smooth,
                    delay: 0.1
                )
                MotionDemoCard(
                    label: "snappy",
                    subtitle: "Button-Tap, Toggle, sofortige Antwort",
                    color: .orange,
                    animation: AppDesign.Motion.snappy,
                    delay: 0.15
                )
                MotionDemoCard(
                    label: "bouncy",
                    subtitle: "Speichern, Abschließen, Erfolg",
                    color: CyclePhase.menstruation.accentColor,
                    animation: AppDesign.Motion.bouncy,
                    delay: 0.2
                )
            }
        }
    }

    // MARK: - Entrance-Staffelung

    private var entranceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Entrance — gestaffelt")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.3), value: appeared)

            StaggeredEntranceDemo()
        }
    }

    // MARK: - Transitions

    private var transitionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Transitions")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.55), value: appeared)

            TransitionDemoCard()
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.6), value: appeared)
        }
    }

    // MARK: - Spring-Vergleich

    private var springSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Spring-Physik")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.7), value: appeared)

            SpringComparisonCard()
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.75), value: appeared)
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text).font(.appTitle).padding(.bottom, 4)
    }
}

// MARK: - Motion Demo Card

private struct MotionDemoCard: View {
    let label: String
    let subtitle: String
    let color: Color
    let animation: Animation
    let delay: Double

    @State private var appeared = false
    @State private var isActive = false

    var body: some View {
        Button {
            withAnimation(animation) { isActive.toggle() }
            if isActive { AppDesign.Haptics.selection() }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(color.opacity(isActive ? 0.9 : 0.15))
                        .frame(width: 52, height: 52)
                    Image(systemName: isActive ? "checkmark" : "play.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(isActive ? .white : color)
                }
                .scaleEffect(isActive ? 1.15 : 1.0)

                VStack(alignment: .leading, spacing: 3) {
                    Text(label)
                        .font(.appHeadline)
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.appCaption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "hand.tap.fill")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .background(
                isActive ? color.opacity(0.12) : AppDesign.Palette.cardBackground,
                in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                    .strokeBorder(color.opacity(isActive ? 0.35 : 0.0), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 14)
        .onAppear { withAnimation(AppDesign.Motion.smooth.delay(delay)) { appeared = true } }
    }
}

// MARK: - Gestaffelte Entrance Demo

private struct StaggeredEntranceDemo: View {
    @State private var trigger = false

    private let phases = CyclePhase.allCases

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                ForEach(Array(phases.enumerated()), id: \.element) { index, phase in
                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(phase.surfaceGradient)
                                .frame(width: 52, height: 52)
                            Image(systemName: phase.symbolName)
                                .font(.system(size: 18, weight: .bold))
                                .foregroundStyle(.white)
                        }
                        Text(phase.shortName)
                            .font(.appCaption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .opacity(trigger ? 1 : 0)
                    .scaleEffect(trigger ? 1 : 0.6)
                    .animation(AppDesign.Motion.bouncy.delay(Double(index) * 0.1), value: trigger)
                }
            }
            .padding(AppDesign.Spacing.cardPadding)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))

            Button {
                trigger = false
                withAnimation(.none) {}
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    trigger = true
                    AppDesign.Haptics.selection()
                }
            } label: {
                Label("Nochmal", systemImage: "arrow.counterclockwise")
                    .font(.appCaption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 14)
                    .background(.secondary.opacity(0.1), in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .onAppear { withAnimation(AppDesign.Motion.bouncy.delay(0.35)) { trigger = true } }
    }
}

// MARK: - Transition Demo

private struct TransitionDemoCard: View {
    @State private var showDetail = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(showDetail ? "Detail sichtbar" : "Zusammengeklappt")
                    .font(.appBody.weight(.semibold))
                    .foregroundStyle(.primary)
                    .transition(.opacity.combined(with: .move(edge: .leading)))
                    .id(showDetail)

                Spacer()

                Button {
                    withAnimation(AppDesign.Motion.smooth) { showDetail.toggle() }
                    AppDesign.Haptics.selection()
                } label: {
                    Image(systemName: showDetail ? "chevron.up" : "chevron.down")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(showDetail ? 0 : 0))
                }
                .buttonStyle(.plain)
            }
            .padding(AppDesign.Spacing.cardPadding)

            if showDetail {
                VStack(alignment: .leading, spacing: 8) {
                    Divider()

                    ForEach(["opacity", "move(edge: .leading)", ".combined(with:)"], id: \.self) { item in
                        HStack(spacing: 10) {
                            Circle()
                                .fill(CyclePhase.follicular.accentColor)
                                .frame(width: 6, height: 6)
                            Text(item)
                                .font(.system(size: 13, weight: .medium, design: .monospaced))
                                .foregroundStyle(.primary)
                        }
                    }
                }
                .padding(.horizontal, AppDesign.Spacing.cardPadding)
                .padding(.bottom, AppDesign.Spacing.cardPadding)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
    }
}

// MARK: - Spring Vergleich

private struct SpringComparisonCard: View {
    @State private var moved = false

    let springs: [(String, Animation, Color)] = [
        ("response: 0.3", .spring(response: 0.3, dampingFraction: 0.7), .blue),
        ("response: 0.6", .spring(response: 0.6, dampingFraction: 0.7), CyclePhase.ovulation.accentColor),
        ("damping: 0.4", .spring(response: 0.4, dampingFraction: 0.4), CyclePhase.menstruation.accentColor),
    ]

    var body: some View {
        VStack(spacing: 14) {
            ForEach(Array(springs.enumerated()), id: \.offset) { index, spring in
                HStack(spacing: 10) {
                    Text(spring.0)
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .frame(width: 110, alignment: .leading)

                    ZStack(alignment: moved ? .trailing : .leading) {
                        Capsule()
                            .fill(spring.2.opacity(0.15))
                            .frame(maxWidth: .infinity)
                            .frame(height: 32)

                        Circle()
                            .fill(spring.2)
                            .frame(width: 28, height: 28)
                            .padding(.horizontal, 2)
                            .animation(spring.1.delay(Double(index) * 0.05), value: moved)
                    }
                }
            }

            Button {
                withAnimation(.none) { moved.toggle() }
                AppDesign.Haptics.selection()
            } label: {
                Label("Abspielen", systemImage: "play.fill")
                    .font(.appCaption.weight(.semibold))
                    .foregroundStyle(CyclePhase.follicular.accentColor)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 16)
                    .background(CyclePhase.follicular.accentColor.opacity(0.12), in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(AppDesign.Spacing.cardPadding)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
    }
}
