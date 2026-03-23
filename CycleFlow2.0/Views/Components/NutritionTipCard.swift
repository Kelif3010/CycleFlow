import SwiftUI

struct NutritionTipCard: View {
    let phase: CyclePhase
    let recommendation: TodayViewModel.NutritionRecommendation

    @State private var showingAllTips = false

    private var tip: NutritionTip { recommendation.tip }

    var body: some View {
        Button {
            showingAllTips = true
        } label: {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "leaf.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(phase.accentColor)
                    Text(String(localized: "nutrition.card.header", defaultValue: "Ernährung heute"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(phase.accentColor)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }

                Text(tip.title)
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.primary)

                if let context = recommendation.context {
                    Text(context)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(phase.accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(
                            phase.accentColor.opacity(0.10),
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(tip.explanation)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "fork.knife")
                        .font(.caption)
                        .foregroundStyle(phase.accentColor.opacity(0.8))
                        .padding(.top, 1)
                    Text(tip.exampleFoods)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(AppDesign.Spacing.cardPadding)
            .background(
                phase.accentColor.opacity(0.07),
                in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                    .strokeBorder(phase.accentColor.opacity(0.18), lineWidth: 1)
            }
        }
        .buttonStyle(ScaleButtonStyle())
        .accessibilityLabel(String(localized: "nutrition.card.accessibility", defaultValue: "Ernährungstipp: \(tip.title)"))
        .accessibilityValue(recommendation.context ?? "")
        .accessibilityHint(String(localized: "nutrition.card.hint", defaultValue: "Tippe für alle Tipps dieser Phase"))
        .sheet(isPresented: $showingAllTips) {
            NutritionTipsDetailSheet(phase: phase)
        }
    }
}

private struct NutritionTipsDetailSheet: View {
    let phase: CyclePhase

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: AppDesign.Spacing.elementSpacing) {
                    ForEach(phase.nutritionTips) { tip in
                        NutritionTipRow(tip: tip, phase: phase)
                    }
                }
                .padding(AppDesign.Spacing.screenPadding)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(
                String(localized: "nutrition.sheet.title", defaultValue: "Ernährung · \(phase.localizedName)")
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
}

private struct NutritionTipRow: View {
    let tip: NutritionTip
    let phase: CyclePhase

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(tip.title)
                .font(.headline.weight(.semibold))

            Text(tip.explanation)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "fork.knife")
                    .font(.caption)
                    .foregroundStyle(phase.accentColor)
                    .padding(.top, 1)
                Text(tip.exampleFoods)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(AppDesign.Spacing.cardPadding)
        .background(
            Color(uiColor: .secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.03), lineWidth: 1)
        }
    }
}
