import SwiftUI

struct DesignPreviewTypographyView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var appeared = false

    private let samples: [(name: String, font: Font, sampleText: String, delay: Double)] = [
        ("appHero", .appHero,     "Tag 14",                    0.05),
        ("appTitle", .appTitle,   "Zyklus-Übersicht",          0.10),
        ("appHeadline", .appHeadline, "Follikelphase",         0.15),
        ("appBody", .appBody,     "Heute ist ein guter Tag für intensives Training.",  0.20),
        ("appCaption", .appCaption, "Letzte Periode · 12 Tage",  0.25),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppDesign.Spacing.sectionSpacing) {
                    scaleSection
                    weightSection
                    combinedSection
                }
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.vertical, AppDesign.Spacing.sectionSpacing)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle("Schriften")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }.fontWeight(.semibold)
                }
            }
            .onAppear { withAnimation(AppDesign.Motion.smooth) { appeared = true } }
        }
    }

    // MARK: - Größen-Skala

    private var scaleSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionLabel("Größen-Skala")
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 8)

            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(samples.enumerated()), id: \.offset) { index, sample in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(sample.sampleText)
                            .font(sample.font)
                        Text(sample.name)
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, AppDesign.Spacing.cardPadding)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 12)
                    .animation(AppDesign.Motion.smooth.delay(sample.delay), value: appeared)

                    if index < samples.count - 1 {
                        Divider().padding(.leading, AppDesign.Spacing.cardPadding)
                    }
                }
            }
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
        }
    }

    // MARK: - Gewichts-Varianten (Bold, Semibold, Regular)

    private var weightSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Gewichts-Varianten (appBody)")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.3), value: appeared)

            VStack(spacing: 8) {
                ForEach([
                    ("Bold", Font.callout.weight(.bold)),
                    ("Semibold", Font.callout.weight(.semibold)),
                    ("Regular", Font.callout),
                    ("Light", Font.callout.weight(.light)),
                ], id: \.0) { label, font in
                    HStack {
                        Text("Zyklustracking für Athletinnen")
                            .font(font)
                        Spacer()
                        Text(label)
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal, AppDesign.Spacing.cardPadding)
                    .padding(.vertical, 10)
                    .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
            .opacity(appeared ? 1 : 0)
            .animation(AppDesign.Motion.smooth.delay(0.35), value: appeared)
        }
    }

    // MARK: - Zusammenspiel (wie in einer echten Karte)

    private var combinedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Kombiniert – wie in einer Karte")
                .opacity(appeared ? 1 : 0)
                .animation(AppDesign.Motion.smooth.delay(0.45), value: appeared)

            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("14")
                        .font(.appHero)
                        .foregroundStyle(CyclePhase.follicular.accentColor)
                    Text("Zyklustag")
                        .font(.appCaption)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 4)
                }

                Text("Follikelphase")
                    .font(.appTitle)

                Text("Östrogen steigt – ideale Zeit für intensives Kraft- und Ausdauertraining.")
                    .font(.appBody)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    capsule("Energie ↑", color: CyclePhase.follicular.accentColor)
                    capsule("Kraft ↑", color: CyclePhase.follicular.accentColor)
                    capsule("Fokus ↑", color: CyclePhase.follicular.accentColor)
                }
            }
            .padding(AppDesign.Spacing.cardPadding)
            .background(
                LinearGradient(
                    colors: [CyclePhase.follicular.accentColor.opacity(0.08), AppDesign.Palette.cardBackground],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                    .strokeBorder(CyclePhase.follicular.accentColor.opacity(0.15), lineWidth: 1)
            )
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 16)
            .animation(AppDesign.Motion.smooth.delay(0.5), value: appeared)
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.appTitle)
            .padding(.bottom, 4)
    }

    private func capsule(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.appCaption)
            .foregroundStyle(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(color.opacity(0.12), in: Capsule())
    }
}
