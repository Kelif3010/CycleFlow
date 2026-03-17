import SwiftUI
import UIKit

struct WeightLogSheet: View {
    @Environment(\.dismiss) private var dismiss

    let makeDraft: () -> WeightLogDraft
    let onSave: @MainActor (WeightLogDraft) async -> Void

    @State private var draft = WeightLogDraft()
    @State private var isSaving = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    DatePicker(
                        String(localized: "sheet.weight.date"),
                        selection: $draft.date,
                        in: ...Date(),
                        displayedComponents: .date
                    )
                    .datePickerStyle(.graphical)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    section(String(localized: "sheet.weight.measurement")) {
                        VStack(alignment: .leading, spacing: 14) {
                            WeightTextFieldRow(
                                title: String(localized: "sheet.weight.value"),
                                placeholder: String(localized: "sheet.weight.placeholder"),
                                text: $draft.weightText,
                                keyboardType: .decimalPad
                            )

                            Text(String(localized: "sheet.weight.hint"))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }

                    section(String(localized: "sheet.weight.noteTitle")) {
                        TextField(
                            String(localized: "sheet.weight.notePlaceholder"),
                            text: $draft.note,
                            axis: .vertical
                        )
                        .textFieldStyle(.plain)
                        .frame(minHeight: 100, alignment: .topLeading)
                    }
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(String(localized: "sheet.weight.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "sheet.log.cancel")) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "sheet.weight.save")) {
                        Task {
                            isSaving = true
                            await onSave(draft)
                            isSaving = false
                            dismiss()
                        }
                    }
                    .disabled(isSaving || draft.parsedWeightKg == nil)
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

private struct WeightTextFieldRow: View {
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
