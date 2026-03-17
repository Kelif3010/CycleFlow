import SwiftUI

struct PeriodLogSheet: View {
    @Environment(\.dismiss) private var dismiss

    let makeDraft: () -> PeriodLogDraft
    let onSave: @MainActor (PeriodLogDraft) async -> Void

    @State private var draft = PeriodLogDraft()
    @State private var isSaving = false

    private let symptomColumns = [
        GridItem(.adaptive(minimum: 112), spacing: 10),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    DatePicker(
                        String(localized: "sheet.log.date"),
                        selection: $draft.date,
                        in: ...Date(),
                        displayedComponents: .date
                    )
                    .datePickerStyle(.graphical)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    section(String(localized: "sheet.log.flow")) {
                        FlowIntensitySelector(selection: $draft.flow)
                    }

                    section(String(localized: "sheet.log.symptoms")) {
                        LazyVGrid(columns: symptomColumns, spacing: 10) {
                            ForEach(Symptom.allCases) { symptom in
                                ToggleChip(
                                    title: symptom.localizedName,
                                    isSelected: draft.symptoms.contains(symptom)
                                ) {
                                    if draft.symptoms.contains(symptom) {
                                        draft.symptoms.remove(symptom)
                                    } else {
                                        draft.symptoms.insert(symptom)
                                    }
                                }
                            }
                        }
                    }

                    section(String(localized: "sheet.log.mood")) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(Mood.allCases) { mood in
                                    ToggleChip(
                                        title: mood.localizedName,
                                        isSelected: draft.mood == mood
                                    ) {
                                        draft.mood = draft.mood == mood ? nil : mood
                                    }
                                }
                            }
                        }
                    }

                    section(String(localized: "sheet.log.energy")) {
                        VStack(alignment: .leading, spacing: 10) {
                            Slider(value: Binding(
                                get: { Double(draft.energyLevel) },
                                set: { draft.energyLevel = Int($0.rounded()) }
                            ), in: 1...5, step: 1)
                            Text("\(draft.energyLevel)")
                                .font(.headline)
                        }
                    }

                    section(String(localized: "sheet.log.notes")) {
                        TextField(
                            String(localized: "sheet.log.notesPlaceholder"),
                            text: $draft.notes,
                            axis: .vertical
                        )
                        .textFieldStyle(.plain)
                        .frame(minHeight: 120, alignment: .topLeading)
                    }
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(String(localized: "sheet.log.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "sheet.log.cancel")) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "sheet.log.save")) {
                        Task {
                            isSaving = true
                            await onSave(draft)
                            isSaving = false
                            dismiss()
                        }
                    }
                    .disabled(isSaving)
                }
            }
        }
        .onAppear {
            draft = makeDraft()
        }
    }

    @ViewBuilder
    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.headline)
            content()
                .padding(18)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
    }
}

private struct FlowIntensitySelector: View {
    @Binding var selection: FlowIntensity

    var body: some View {
        VStack(spacing: 10) {
            ForEach(FlowIntensity.allCases) { intensity in
                Button {
                    selection = intensity
                } label: {
                    HStack {
                        Text(intensity.localizedName)
                        Spacer()
                        if selection == intensity {
                            Image(systemName: "checkmark.circle.fill")
                        }
                    }
                    .padding(14)
                    .background(selection == intensity ? CyclePhase.menstruation.secondaryColor : Color.white.opacity(0.0001), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct ToggleChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .background(isSelected ? Color.primary.opacity(0.12) : Color.white.opacity(0.0001), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}
