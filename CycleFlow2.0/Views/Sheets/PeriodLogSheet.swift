import SwiftUI

struct PeriodLogSheet: View {
    @Environment(\.dismiss) private var dismiss

    let makeDraft: () -> PeriodLogDraft
    let onSave: @MainActor (PeriodLogDraft) async throws -> Void
    let suggestedSymptoms: Set<Symptom>

    @State private var draft = PeriodLogDraft()
    @State private var isSaving = false

    private let symptomColumns = [
        GridItem(.adaptive(minimum: 100), spacing: 8),
    ]

    init(
        suggestedSymptoms: Set<Symptom> = [],
        makeDraft: @escaping () -> PeriodLogDraft,
        onSave: @escaping @MainActor (PeriodLogDraft) async throws -> Void
    ) {
        self.suggestedSymptoms = suggestedSymptoms
        self.makeDraft = makeDraft
        self.onSave = onSave
    }

    var body: some View {
        SheetContainer(
            title: String(localized: "sheet.log.title", defaultValue: "Zyklus loggen"),
            actionButtonTitle: String(localized: "sheet.log.save", defaultValue: "Speichern"),
            isActionDisabled: isSaving,
            onAction: {
                isSaving = true
                defer { isSaving = false }
                try await onSave(draft)
                dismiss()
            },
            onCancel: {
                dismiss()
            }
        ) {
            // 1. Date & Flow (Core Data)
            PremiumSection {
                DatePicker(
                    String(localized: "sheet.log.date"),
                    selection: $draft.date,
                    in: ...Date(),
                    displayedComponents: .date
                )
                .datePickerStyle(.compact)
                
                Divider()
                
                VStack(alignment: .leading, spacing: 12) {
                    Label(String(localized: "sheet.log.flow"), systemImage: "drop.fill")
                        .font(.headline)
                        .foregroundStyle(.red)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(FlowIntensity.allCases) { intensity in
                                SelectionChip(
                                    title: intensity.localizedName,
                                    isSelected: draft.flow == intensity,
                                    color: .red
                                ) {
                                    draft.flow = intensity
                                }
                            }
                        }
                    }
                }
            }

            // 2. Symptoms
            PremiumSection(String(localized: "sheet.log.symptoms")) {
                if suggestedSymptoms.isEmpty == false {
                    Label(
                        String(localized: "sheet.log.symptoms.suggested", defaultValue: "Oft bei dir"),
                        systemImage: "sparkle"
                    )
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.purple.opacity(0.7))
                }
                LazyVGrid(columns: symptomColumns, spacing: 8) {
                    ForEach(Symptom.allCases) { symptom in
                        ZStack(alignment: .topTrailing) {
                            SelectionChip(
                                title: symptom.localizedName,
                                isSelected: draft.symptoms.contains(symptom),
                                color: .purple
                            ) {
                                if draft.symptoms.contains(symptom) {
                                    draft.symptoms.remove(symptom)
                                } else {
                                    draft.symptoms.insert(symptom)
                                }
                            }

                            if suggestedSymptoms.contains(symptom) && draft.symptoms.contains(symptom) == false {
                                Circle()
                                    .fill(Color.purple)
                                    .frame(width: 8, height: 8)
                                    .offset(x: 2, y: -2)
                            }
                        }
                    }
                }
            }

            // 3. Mood & Energy
            PremiumSection {
                VStack(spacing: 20) {
                    // Mood
                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "sheet.log.mood"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(Mood.allCases) { mood in
                                    SelectionChip(
                                        title: mood.localizedName,
                                        isSelected: draft.mood == mood,
                                        color: .blue
                                    ) {
                                        draft.mood = draft.mood == mood ? nil : mood
                                    }
                                }
                            }
                        }
                    }
                    
                    Divider()
                    
                    // Energy
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label(String(localized: "sheet.log.energy"), systemImage: "bolt.fill")
                            Spacer()
                            Text("\(draft.energyLevel)")
                                .font(.headline)
                                .foregroundStyle(.orange)
                        }
                        
                        Slider(value: Binding(
                            get: { Double(draft.energyLevel) },
                            set: { draft.energyLevel = Int($0.rounded()) }
                        ), in: 1...5, step: 1)
                        .tint(.orange)
                    }
                }
            }

            // 4. Notes
            PremiumSection(String(localized: "sheet.log.notes")) {
                TextField(
                    String(localized: "sheet.log.notesPlaceholder"),
                    text: $draft.notes,
                    axis: .vertical
                )
                .lineLimit(3...6)
            }
        }
        .onAppear {
            draft = makeDraft()
        }
    }
}
