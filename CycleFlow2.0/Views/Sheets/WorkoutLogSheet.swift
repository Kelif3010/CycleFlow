import SwiftUI
import UIKit

struct WorkoutLogSheet: View {
    @Environment(\.dismiss) private var dismiss

    let makeDraft: () -> WorkoutLogDraft
    let onSave: @MainActor (WorkoutLogDraft) async -> Void

    @State private var draft = WorkoutLogDraft()
    @State private var isSaving = false

    private let kindColumns = [
        GridItem(.adaptive(minimum: 108), spacing: 10),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    DatePicker(
                        String(localized: "sheet.workout.date"),
                        selection: $draft.date,
                        in: ...Date(),
                        displayedComponents: .date
                    )
                    .datePickerStyle(.graphical)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    section(String(localized: "sheet.workout.kind")) {
                        LazyVGrid(columns: kindColumns, spacing: 10) {
                            ForEach(WorkoutKind.allCases) { kind in
                                Button {
                                    draft.kind = kind
                                } label: {
                                    VStack(spacing: 10) {
                                        Image(systemName: kind.symbolName)
                                            .font(.title3.weight(.semibold))
                                        Text(kind.localizedName)
                                            .font(.subheadline.weight(.medium))
                                            .multilineTextAlignment(.center)
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 88)
                                    .padding(.horizontal, 10)
                                    .background(
                                        draft.kind == kind ? Color.primary.opacity(0.12) : Color.white.opacity(0.0001),
                                        in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    section(String(localized: "sheet.workout.basics")) {
                        VStack(alignment: .leading, spacing: 14) {
                            WorkoutTextFieldRow(
                                title: String(localized: "sheet.workout.titleField"),
                                placeholder: String(localized: "sheet.workout.titlePlaceholder"),
                                text: $draft.title
                            )

                            Stepper(value: $draft.durationMinutes, in: 5...240, step: 5) {
                                HStack {
                                    Text(String(localized: "sheet.workout.duration"))
                                    Spacer()
                                    Text(
                                        String(
                                            format: String(localized: "sheet.workout.durationValue"),
                                            locale: .current,
                                            draft.durationMinutes
                                        )
                                    )
                                    .fontWeight(.semibold)
                                }
                            }
                        }
                    }

                    section(String(localized: "sheet.workout.exertion")) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text(String(localized: "sheet.workout.exertionValue"))
                                Spacer()
                                Text(
                                    String(
                                        format: String(localized: "sheet.workout.exertionValueFormat"),
                                        locale: .current,
                                        draft.perceivedExertion
                                    )
                                )
                                .font(.headline)
                            }

                            Slider(
                                value: Binding(
                                    get: { Double(draft.perceivedExertion) },
                                    set: { draft.perceivedExertion = Int($0.rounded()) }
                                ),
                                in: 1...10,
                                step: 1
                            )

                            Text(String(localized: "sheet.workout.exertionHint"))
                                .font(.footnote)
                                .foregroundStyle(.secondary)

                            HStack(spacing: 10) {
                                ForEach(WorkoutPerformanceFeeling.allCases) { feeling in
                                    WorkoutToggleChip(
                                        title: feeling.localizedName,
                                        isSelected: draft.performanceFeeling == feeling
                                    ) {
                                        draft.performanceFeeling = feeling
                                    }
                                }
                            }
                        }
                    }

                    section(String(localized: "sheet.workout.details")) {
                        VStack(alignment: .leading, spacing: 14) {
                            WorkoutTextFieldRow(
                                title: String(localized: "sheet.workout.exercise"),
                                placeholder: String(localized: "sheet.workout.exercisePlaceholder"),
                                text: $draft.exerciseName
                            )

                            HStack(spacing: 12) {
                                WorkoutTextFieldRow(
                                    title: String(localized: "sheet.workout.weight"),
                                    placeholder: String(localized: "sheet.workout.weightPlaceholder"),
                                    text: $draft.weightText,
                                    keyboardType: .decimalPad
                                )

                                WorkoutTextFieldRow(
                                    title: String(localized: "sheet.workout.repetitions"),
                                    placeholder: String(localized: "sheet.workout.repetitionsPlaceholder"),
                                    text: $draft.repetitionsText,
                                    keyboardType: .numberPad
                                )
                            }

                            Toggle(String(localized: "sheet.workout.personalRecord"), isOn: $draft.isPersonalRecord)
                                .toggleStyle(.switch)
                        }
                    }

                    section(String(localized: "sheet.workout.notes")) {
                        TextField(
                            String(localized: "sheet.workout.notesPlaceholder"),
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
            .navigationTitle(String(localized: "sheet.workout.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "sheet.log.cancel")) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "sheet.workout.save")) {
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

private struct WorkoutTextFieldRow: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            TextField(placeholder, text: $text)
                .keyboardType(keyboardType)
                .textFieldStyle(.roundedBorder)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct WorkoutToggleChip: View {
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
                .background(
                    isSelected ? Color.primary.opacity(0.12) : Color.white.opacity(0.0001),
                    in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                )
        }
        .buttonStyle(.plain)
    }
}
