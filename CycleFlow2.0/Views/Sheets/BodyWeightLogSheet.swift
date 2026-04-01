import SwiftUI
import SwiftData

struct BodyWeightLogSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    let settings: CycleSettings
    let records: [CycleRecord]
    
    @State private var viewModel = BodyWeightLogViewModel()
    @State private var isSaving = false
    
    var body: some View {
        SheetContainer(
            title: String(localized: "body.weight.log.title", defaultValue: "Gewicht"),
            subtitle: viewModel.date.formatted(date: .abbreviated, time: .omitted),
            actionButtonTitle: String(localized: "body.weight.log.save", defaultValue: "Speichern"),
            isActionDisabled: isSaving,
            onAction: {
                isSaving = true
                defer { isSaving = false }

                try viewModel.save(modelContext: modelContext)
                dismiss()
            },
            onCancel: {
                dismiss()
            }
        ) {
            // 1. Context Card (Phase Validation)
            if let phase = viewModel.currentPhase {
                HStack(alignment: .top, spacing: 16) {
                    Text(phase.emoji)
                        .font(.system(size: 32))
                        .frame(width: 40)
                        .accessibilityHidden(true)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(phase.localizedName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(phase.accentColor)
                        
                        Text(viewModel.phaseContextMessage)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(phase.secondaryColor.opacity(0.3), in: RoundedRectangle(cornerRadius: 20))
            }
            
            // 2. Weight Input (Hero)
            PremiumSection {
                VStack(spacing: 24) {
                    DatePicker(
                        String(localized: "body.weight.log.date", defaultValue: "Datum"),
                        selection: $viewModel.date,
                        in: ...Date(),
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)
                    .onChange(of: viewModel.date) { _, _ in
                        viewModel.updateContext(settings: settings, records: records)
                    }
                    
                    Divider()
                    
                    LargeValueInput(
                        value: $viewModel.weight,
                        unit: String(localized: "body.weight.log.unit", defaultValue: "kg"),
                        range: 30...200,
                        step: 0.1,
                        color: .primary
                    )
                }
            }
            
            // 3. Bloating (Validation Feature)
            if viewModel.shouldShowBloatingToggle {
                Button {
                    withAnimation {
                        viewModel.isBloated.toggle()
                    }
                } label: {
                    HStack(spacing: 16) {
                        Image(systemName: viewModel.isBloated ? "checkmark.circle.fill" : "circle")
                            .font(.title2)
                            .foregroundStyle(viewModel.isBloated ? .blue : .secondary)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(String(localized: "body.weight.log.bloating", defaultValue: "Ich fühle mich aufgebläht"))
                                .font(.headline)
                                .foregroundStyle(.primary)
                            
                            Text(String(localized: "body.weight.log.bloatingHelp", defaultValue: "Kann rund um die Lutealphase oder Periode mit Wasser zusammenhängen"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(16)
                    .background(
                        viewModel.isBloated ? Color.blue.opacity(0.1) : Color.primary.opacity(0.03),
                        in: RoundedRectangle(cornerRadius: 16)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(viewModel.isBloated ? Color.blue : Color.clear, lineWidth: 1)
                    )
                }
                .buttonStyle(ScaleButtonStyle())
                .accessibilityValue(
                    viewModel.isBloated
                    ? String(localized: "body.weight.log.bloatingState.on", defaultValue: "Ausgewählt")
                    : String(localized: "body.weight.log.bloatingState.off", defaultValue: "Nicht ausgewählt")
                )
            }
            
            // 4. Notes
            PremiumSection(String(localized: "body.weight.log.notes.title", defaultValue: "Notiz")) {
                TextField(
                    String(localized: "body.weight.log.notes.placeholder", defaultValue: "Wie fühlst du dich?"),
                    text: $viewModel.notes,
                    axis: .vertical
                )
                .lineLimit(2...4)
            }
        }
        .onAppear {
            viewModel.updateContext(settings: settings, records: records)
        }
    }
}

// Helper for emoji since it might not be in CyclePhase yet or needs import
private extension CyclePhase {
    var emoji: String {
        switch self {
        case .menstruation: return "🩸"
        case .follicular: return "🌱"
        case .ovulation: return "🥚"
        case .luteal: return "🌙"
        }
    }
}
