import SwiftUI

struct MorningCheckinSheet: View {
    @Environment(\.dismiss) private var dismiss

    let onSave: @MainActor (MorningCheckinData) -> Void
    let onSkip: @MainActor () -> Void

    @State private var viewModel = MorningCheckinViewModel()

    private let energyEmojis = ["😴", "😐", "🙂", "💪", "⚡️"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    energySection
                    motivationSection
                    painSection
                    noteSection
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(String(localized: "checkin.title", defaultValue: "Wie geht es dir heute?"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(String(localized: "checkin.skip", defaultValue: "Überspringen")) {
                        onSkip()
                        dismiss()
                    }
                    .foregroundStyle(.secondary)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button(String(localized: "checkin.done", defaultValue: "Fertig")) {
                        viewModel.save()
                        let data = MorningCheckinData(
                            energyLevel: viewModel.energyLevel,
                            motivationLevel: viewModel.motivationLevel,
                            hasPain: viewModel.hasPain,
                            note: viewModel.note
                        )
                        onSave(data)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Sections

    private var energySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel(String(localized: "checkin.energy.label", defaultValue: "ENERGIE"))

            HStack(spacing: 0) {
                ForEach(1...5, id: \.self) { level in
                    Button {
                        viewModel.energyLevel = level
                    } label: {
                        VStack(spacing: 4) {
                            Text(energyEmojis[level - 1])
                                .font(.system(size: 30))
                            Circle()
                                .fill(viewModel.energyLevel == level ? Color.accentColor : Color.clear)
                                .frame(width: 6, height: 6)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(
                            viewModel.energyLevel == level
                                ? Color.accentColor.opacity(0.10)
                                : Color.clear,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(energyEmojis[level - 1])
                    .accessibilityAddTraits(viewModel.energyLevel == level ? .isSelected : [])
                }
            }
            .padding(4)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private var motivationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel(String(localized: "checkin.motivation.label", defaultValue: "MOTIVATION"))

            HStack(spacing: 10) {
                motivationChip(1, label: String(localized: "checkin.motivation.low", defaultValue: "Niedrig"))
                motivationChip(2, label: String(localized: "checkin.motivation.medium", defaultValue: "Mittel"))
                motivationChip(3, label: String(localized: "checkin.motivation.high", defaultValue: "Hoch"))
            }
        }
    }

    private var painSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel(String(localized: "checkin.pain.label", defaultValue: "BESCHWERDEN"))

            Toggle(
                String(localized: "checkin.pain.toggle", defaultValue: "Schmerzen oder Beschwerden heute"),
                isOn: $viewModel.hasPain
            )
            .padding(14)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private var noteSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel(String(localized: "checkin.note.label", defaultValue: "NOTIZ (OPTIONAL)"))

            TextField(
                String(localized: "checkin.note.placeholder", defaultValue: "Kurze Notiz zu heute…"),
                text: $viewModel.note
            )
            .padding(14)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    // MARK: - Helpers

    private func sectionLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(.secondary)
            .tracking(1.0)
    }

    private func motivationChip(_ level: Int, label: String) -> some View {
        let isSelected = viewModel.motivationLevel == level
        return Button {
            viewModel.motivationLevel = level
        } label: {
            Text(label)
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(
                    isSelected ? Color.accentColor : Color(uiColor: .secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                )
                .foregroundStyle(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
