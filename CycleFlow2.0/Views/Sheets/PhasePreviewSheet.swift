import SwiftUI

struct PhasePreviewSheet: View {
    @Environment(\.dismiss) private var dismiss

    let day: CalendarViewModel.CalendarDay
    let settings: CycleSettings

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    phaseHero
                    moodSection
                    tendencySection
                    rhythmSection
                    footerDisclaimer
                }
                .padding(AppDesign.Spacing.screenPadding)
                .padding(.bottom, 32)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle(
                day.date.formatted(.dateTime.day().month(.abbreviated))
                + " · "
                + String(localized: "phase.preview.navSuffix", defaultValue: "Vorschau")
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) {
                        dismiss()
                    }
                }
            }
        }
    }

    // MARK: - Phase Hero

    private var phaseHero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(day.phase.localizedName)
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(day.phase.accentColor)

                    Text(
                        String(
                            format: String(localized: "calendar.detail.cycleDay", defaultValue: "Zyklustag %lld"),
                            day.cycleDay
                        )
                    )
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
                }

                Spacer()

                Text(String(localized: "phase.preview.badge", defaultValue: "Vorschau"))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(day.phase.accentColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(day.phase.accentColor.opacity(0.12), in: Capsule())
            }
        }
        .padding(22)
        .background(
            LinearGradient(
                colors: [
                    day.phase.accentColor.opacity(0.16),
                    day.phase.secondaryColor.opacity(0.64)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 26, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(day.phase.accentColor.opacity(0.15), lineWidth: 1)
        }
    }

    // MARK: - Mood / Phase Context

    private var moodSection: some View {
        previewSection(
            title: String(localized: "phase.preview.mood.title", defaultValue: "Stimmungs-Check")
        ) {
            Text(day.phase.heroSummary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Tendency Tiles

    private var tendencySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "phase.preview.tendency.title", defaultValue: "Körper & Energie"))
                .font(.headline.weight(.semibold))

            HStack(spacing: 12) {
                tendencyTile(
                    icon: energyIcon,
                    label: energyLabel,
                    subtitle: String(localized: "phase.preview.energy", defaultValue: "Energie")
                )
                tendencyTile(
                    icon: recoveryIcon,
                    label: recoveryLabel,
                    subtitle: String(localized: "phase.preview.recovery", defaultValue: "Erholung")
                )
            }
        }
    }

    private func tendencyTile(icon: String, label: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(day.phase.accentColor)

            Text(label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)

            Text(subtitle)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.05), lineWidth: 1)
        }
    }

    // MARK: - Rhythm Section

    private var rhythmSection: some View {
        previewSection(
            title: String(localized: "phase.preview.rhythm.title", defaultValue: "Dein Rhythmus")
        ) {
            HStack(alignment: .top, spacing: 14) {
                ZStack {
                    Circle()
                        .fill(day.phase.accentColor.opacity(0.12))
                        .frame(width: 44, height: 44)
                    Image(systemName: rhythmIcon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(day.phase.accentColor)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(rhythmTitle)
                        .font(.subheadline.weight(.semibold))
                    Text(day.phase.gymTip)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    // MARK: - Footer

    private var footerDisclaimer: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.shield")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.top, 1)

            Text(
                String(
                    localized: "phase.preview.footer",
                    defaultValue: "Diese Vorschau basiert auf deiner Phasenlänge. Dein Körper entscheidet — nutze dies als Kontext, nicht als Vorgabe."
                )
            )
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    // MARK: - Phase-specific Properties

    private var energyIcon: String {
        switch day.phase {
        case .follicular:   return "arrow.up.right"
        case .ovulation:    return "bolt.fill"
        case .luteal:       return "arrow.left.and.right"
        case .menstruation: return "arrow.down.right"
        }
    }

    private var energyLabel: String {
        switch day.phase {
        case .follicular:   return String(localized: "phase.preview.energy.rising", defaultValue: "Steigend")
        case .ovulation:    return String(localized: "phase.preview.energy.high", defaultValue: "Hoch")
        case .luteal:       return String(localized: "phase.preview.energy.variable", defaultValue: "Variabel")
        case .menstruation: return String(localized: "phase.preview.energy.low", defaultValue: "Niedrig")
        }
    }

    private var recoveryIcon: String {
        switch day.phase {
        case .follicular:   return "leaf.fill"
        case .ovulation:    return "hare.fill"
        case .luteal:       return "heart.fill"
        case .menstruation: return "bed.double.fill"
        }
    }

    private var recoveryLabel: String {
        switch day.phase {
        case .follicular:   return String(localized: "phase.preview.recovery.light", defaultValue: "Leicht")
        case .ovulation:    return String(localized: "phase.preview.recovery.short", defaultValue: "Kurz")
        case .luteal:       return String(localized: "phase.preview.recovery.important", defaultValue: "Wichtig")
        case .menstruation: return String(localized: "phase.preview.recovery.priority", defaultValue: "Priorität")
        }
    }

    private var rhythmTitle: String {
        switch day.phase {
        case .follicular:   return String(localized: "phase.preview.rhythm.follicular", defaultValue: "Aufbau & Energie")
        case .ovulation:    return String(localized: "phase.preview.rhythm.ovulation", defaultValue: "Dein Power-Peak")
        case .luteal:       return String(localized: "phase.preview.rhythm.luteal", defaultValue: "Sanfte Kraft")
        case .menstruation: return String(localized: "phase.preview.rhythm.menstruation", defaultValue: "Zeit der Ruhe")
        }
    }

    private var rhythmIcon: String {
        switch day.phase {
        case .follicular:   return "flame.fill"
        case .ovulation:    return "sparkles"
        case .luteal:       return "figure.mind.and.body"
        case .menstruation: return "moon.fill"
        }
    }
}

// MARK: - Section Helper

@ViewBuilder
private func previewSection<Content: View>(
    title: String,
    @ViewBuilder content: () -> Content
) -> some View {
    VStack(alignment: .leading, spacing: 10) {
        Text(title)
            .font(.headline.weight(.semibold))

        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.05), lineWidth: 1)
            }
    }
}
