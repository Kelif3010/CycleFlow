import SwiftUI
import SwiftData

struct WorkoutLogSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    let settings: CycleSettings
    let records: [CycleRecord]
    let workouts: [WorkoutEntry]

    @State private var viewModel = WorkoutLogViewModel()
    @State private var isSaving = false
    
    private let typeColumns = [
        GridItem(.flexible()),
        GridItem(.flexible()),
        GridItem(.flexible())
    ]
    
    var body: some View {
        SheetContainer(
            title: String(localized: "workout.log.title", defaultValue: "Training loggen"),
            actionButtonTitle: String(localized: "workout.log.save", defaultValue: "Training speichern"),
            isActionDisabled: isSaving,
            onAction: {
                isSaving = true
                defer { isSaving = false }

                try viewModel.save(
                    modelContext: modelContext,
                    settings: settings,
                    records: records
                )
                dismiss()
            },
            onCancel: {
                dismiss()
            }
        ) {
            // 0. "Wie letztes Mal" smart default (only shown when prior workouts exist)
            lastWorkoutBanner

            // 1. Date & Duration (Grouped)
            PremiumSection {
                DatePicker(
                    String(localized: "workout.log.date"),
                    selection: $viewModel.date,
                    in: ...Date(),
                    displayedComponents: .date
                )
                .datePickerStyle(.compact)
                
                Divider()
                
                HStack {
                    Label(String(localized: "workout.log.duration"), systemImage: "clock")
                        .font(.headline)
                    Spacer()
                    Stepper(value: $viewModel.durationMinutes, in: 5...300, step: 5) {
                        Text("\(viewModel.durationMinutes) min")
                            .font(.headline)
                            .foregroundStyle(.blue)
                            .contentTransition(.numericText())
                    }
                }
            }
            
            // 2. Workout Type
            PremiumSection(String(localized: "workout.log.type")) {
                LazyVGrid(columns: typeColumns, spacing: 12) {
                    ForEach(WorkoutType.allCases) { type in
                        WorkoutTypeButton(
                            type: type,
                            isSelected: viewModel.selectedType == type
                        ) {
                            viewModel.selectedType = type
                        }
                    }
                }
            }
            
            // 3. RPE (Rate of Perceived Exertion)
            PremiumSection(String(localized: "workout.log.rpe.title")) {
                VStack(spacing: 16) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(viewModel.rpe)")
                            .font(.system(size: 48, weight: .bold, design: .rounded))
                            .foregroundStyle(rpeColor(viewModel.rpe))
                            .contentTransition(.numericText())
                        Text("/ 10")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                    
                    Text(rpeDescription(viewModel.rpe))
                        .font(.headline)
                        .foregroundStyle(.secondary)
                    
                    Slider(value: Binding(
                        get: { Double(viewModel.rpe) },
                        set: { viewModel.rpe = Int($0.rounded()) }
                    ), in: 1...10, step: 1)
                    .tint(rpeColor(viewModel.rpe))
                    
                    HStack {
                        Text(String(localized: "workout.log.rpe.low"))
                        Spacer()
                        Text(String(localized: "workout.log.rpe.high"))
                    }
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                }
            }
            
            // 4. Feel & PR
            PremiumSection {
                VStack(spacing: 20) {
                    // Feel
                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "workout.log.feel.title"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(WorkoutFeel.allCases) { feel in
                                    SelectionChip(
                                        title: feel.localizedName,
                                        isSelected: viewModel.feel == feel,
                                        color: .purple
                                    ) {
                                        viewModel.feel = feel
                                    }
                                }
                            }
                        }
                    }
                    
                    Divider()
                    
                    // PR Toggle
                    Toggle(isOn: $viewModel.isPR) {
                        HStack {
                            Image(systemName: "trophy.fill")
                                .foregroundStyle(viewModel.isPR ? .yellow : .secondary)
                                .font(.title3)
                            
                            VStack(alignment: .leading) {
                                Text(String(localized: "workout.log.pr.label"))
                                    .font(.headline)
                                if viewModel.isPR {
                                    Text("Neuer Rekord!")
                                        .font(.caption)
                                        .foregroundStyle(.yellow)
                                }
                            }
                        }
                    }
                    .tint(.yellow)
                    
                    if viewModel.isPR {
                        HStack(spacing: 12) {
                            TextField("Value", value: $viewModel.prValue, format: .number)
                                .keyboardType(.decimalPad)
                                .textFieldStyle(.roundedBorder)
                                .font(.title3)
                            
                            Picker("Unit", selection: $viewModel.prUnit) {
                                Text("kg").tag("kg")
                                Text("lbs").tag("lbs")
                                Text("km").tag("km")
                                Text("min").tag("min")
                            }
                            .pickerStyle(.menu)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
                        }
                        .transition(.scale.combined(with: .opacity))
                    }
                }
            }
            
            // 5. Notes
            PremiumSection(String(localized: "workout.log.notes")) {
                TextField(
                    String(localized: "workout.log.notesPlaceholder"),
                    text: $viewModel.notes,
                    axis: .vertical
                )
                .lineLimit(3...6)
            }
        }
    }
    
    @ViewBuilder
    private var lastWorkoutBanner: some View {
        if let last = workouts.sorted(by: { $0.date > $1.date }).first,
           let type = WorkoutType(rawValue: last.workoutType) {
            Button {
                viewModel.applyLastWorkout(from: workouts)
                AppDesign.Haptics.selection()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.counterclockwise.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.blue)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "workout.log.lastWorkout.label", defaultValue: "Wie letztes Mal"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.blue)
                        Text("\(type.localizedName) · \(Int(last.durationSeconds / 60)) min · RPE \(last.rpe)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(.blue.opacity(0.07), in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                        .strokeBorder(.blue.opacity(0.15), lineWidth: 1)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                String(localized: "workout.log.lastWorkout.accessibility",
                       defaultValue: "Wie letztes Mal übernehmen: \(type.localizedName), \(Int(last.durationSeconds / 60)) Minuten, RPE \(last.rpe)")
            )
        }
    }

    private func rpeColor(_ value: Int) -> Color {
        switch value {
        case 1...4: return .green
        case 5...7: return .orange
        case 8...10: return .red
        default: return .blue
        }
    }
    
    private func rpeDescription(_ value: Int) -> String {
        switch value {
        case 1...2: return String(localized: "workout.rpe.1_2")
        case 3...4: return String(localized: "workout.rpe.3_4")
        case 5...6: return String(localized: "workout.rpe.5_6")
        case 7...8: return String(localized: "workout.rpe.7_8")
        case 9: return String(localized: "workout.rpe.9")
        case 10: return String(localized: "workout.rpe.10")
        default: return ""
        }
    }
}

private struct WorkoutTypeButton: View {
    let type: WorkoutType
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Text(type.emoji)
                    .font(.title)
                    .scaleEffect(isSelected ? 1.1 : 1.0)
                    .animation(.spring(response: 0.3), value: isSelected)
                Text(type.localizedName)
                    .font(.caption2.weight(.medium))
                    .lineLimit(1)
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                isSelected ? Color.accentColor.opacity(0.15) : Color.primary.opacity(0.03),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.accentColor, lineWidth: 2)
                }
            }
        }
        .buttonStyle(ScaleButtonStyle())
    }
}
