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
        GridItem(.flexible(), spacing: 14),
        GridItem(.flexible(), spacing: 14),
    ]

    private var selectedPhase: CyclePhase {
        let calculator = CycleCalculator()
        let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
        let cycleDay = calculator.cycleDay(
            from: settings.lastPeriodStartDate,
            cycleLength: cycleLength,
            referenceDate: viewModel.date
        )
        return calculator.phase(cycleDay: cycleDay, periodDuration: periodDuration, cycleLength: cycleLength)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                backgroundLayer

                ScrollView {
                    VStack(spacing: 24) {
                        headerSection
                        progressSection
                        lastWorkoutBanner
                        typeSection
                        durationAndIntensitySection
                        prSection
                        feelSection
                        heroTipSection
                        notesSection
                    }
                    .padding(.horizontal, AppDesign.Spacing.screenPadding)
                    .padding(.top, 18)
                    .padding(.bottom, 140)
                }
                .scrollIndicators(.hidden)
                .ifAvailableiOS26Workout { view in
                    view.scrollEdgeEffectStyle(.soft, for: .top)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                footer
            }
            .presentationBackground(.clear)
        }
    }

    private var backgroundLayer: some View {
        ZStack {
            LinearGradient(
                colors: [
                    selectedPhase.secondaryColor.opacity(0.35),
                    AppDesign.Palette.screenBackground,
                    selectedPhase.accentColor.opacity(0.16),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(selectedPhase.accentColor.opacity(0.16))
                .frame(width: 300, height: 300)
                .blur(radius: 80)
                .offset(x: 160, y: -180)

            Circle()
                .fill(selectedPhase.secondaryColor.opacity(0.45))
                .frame(width: 320, height: 320)
                .blur(radius: 100)
                .offset(x: -140, y: 260)
        }
    }

    private var headerSection: some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.headline.weight(.bold))
                    .frame(width: 42, height: 42)
                    .foregroundStyle(.primary)
            }
            .modifier(WorkoutGlassSurface(cornerRadius: 21))
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "common.close", defaultValue: "Schließen"))

            Text(String(localized: "workout.log.title", defaultValue: "Training loggen"))
                .font(.title3.weight(.bold))

            Spacer()

            Image(systemName: "sparkles")
                .font(.title3.weight(.bold))
                .foregroundStyle(selectedPhase.accentColor)
        }
    }

    private var progressSection: some View {
        VStack(spacing: 10) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(selectedPhase.localizedName.uppercased())
                        .font(.caption.weight(.bold))
                        .tracking(1.4)
                        .foregroundStyle(selectedPhase.accentColor)

                    Text(phaseWorkoutHeadline)
                        .font(.title2.weight(.bold))
                        .italic()
                }

                Spacer()

                Text(String(localized: "workout.log.progress", defaultValue: "Schritt 2 von 3"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.08))

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [selectedPhase.accentColor, selectedPhase.secondaryColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: proxy.size.width * 0.66)
                }
            }
            .frame(height: 6)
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
                HStack(spacing: 12) {
                    Image(systemName: "arrow.counterclockwise.circle.fill")
                        .font(.title3)
                        .foregroundStyle(selectedPhase.accentColor)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "workout.log.lastWorkout.label", defaultValue: "Wie letztes Mal"))
                            .font(.subheadline.weight(.semibold))
                        Text("\(type.localizedName) · \(Int(last.durationSeconds / 60)) min · RPE \(last.rpe)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(16)
            }
            .modifier(WorkoutGlassSurface(cornerRadius: 26))
            .buttonStyle(.plain)
            .accessibilityLabel(
                String(
                    localized: "workout.log.lastWorkout.accessibility",
                    defaultValue: "Wie letztes Mal übernehmen: \(type.localizedName), \(Int(last.durationSeconds / 60)) Minuten, RPE \(last.rpe)"
                )
            )
        }
    }

    private var typeSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "workout.log.type.pick", defaultValue: "Sportart auswählen"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            LazyVGrid(columns: typeColumns, spacing: 14) {
                ForEach(WorkoutType.allCases) { type in
                    workoutTypeCard(type)
                }
            }
        }
    }

    private var durationAndIntensitySection: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Text(String(localized: "workout.log.duration", defaultValue: "Dauer"))
                    .font(.caption.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(.secondary)

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(viewModel.durationMinutes)")
                        .font(.system(.largeTitle, design: .rounded, weight: .black))
                    Text("min")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                }
                .accessibilityHidden(true)

                Stepper("", value: $viewModel.durationMinutes, in: 5...300, step: 5)
                    .labelsHidden()
                    .tint(selectedPhase.accentColor)
                    .accessibilityLabel(String(localized: "workout.log.duration", defaultValue: "Dauer"))
                    .accessibilityValue(String(format: String(localized: "workout.log.duration.minutes", defaultValue: "%@ Minuten"), "\(viewModel.durationMinutes)"))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .modifier(WorkoutGlassSurface(cornerRadius: 28))

            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(String(localized: "workout.log.rpe.title", defaultValue: "Anstrengung"))
                        .font(.caption.weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Text("Level \(viewModel.rpe)")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(selectedPhase.accentColor)
                }

                Slider(
                    value: Binding(
                        get: { Double(viewModel.rpe) },
                        set: { viewModel.rpe = Int($0.rounded()) }
                    ),
                    in: 1...10,
                    step: 1
                )
                .tint(selectedPhase.accentColor)
                .accessibilityLabel(String(localized: "workout.log.rpe.title", defaultValue: "Anstrengung"))
                .accessibilityValue("Level \(viewModel.rpe) – \(rpeDescription(viewModel.rpe))")

                HStack {
                    Text(String(localized: "workout.log.rpe.low", defaultValue: "Niedrig"))
                    Spacer()
                    Text(String(localized: "workout.log.rpe.high", defaultValue: "Hoch"))
                }
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)

                Text(rpeDescription(viewModel.rpe))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .modifier(WorkoutGlassSurface(cornerRadius: 28))
        }
    }

    private var prSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label {
                    Text(String(localized: "workout.log.pr.label", defaultValue: "Persönlicher Rekord"))
                } icon: {
                    Image(systemName: "trophy.fill")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

                Spacer()

                Toggle("", isOn: $viewModel.isPR)
                    .labelsHidden()
                    .tint(selectedPhase.accentColor)
            }

            if viewModel.isPR {
                VStack(alignment: .leading, spacing: 10) {
                    Text(String(localized: "workout.log.pr.details", defaultValue: "PR Details eingeben"))
                        .font(.caption.weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(selectedPhase.accentColor)

                    TextField(
                        String(localized: "workout.log.pr.placeholder", defaultValue: "z.B. 80"),
                        value: $viewModel.prValue,
                        format: .number
                    )
                    .keyboardType(.decimalPad)
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .textFieldStyle(.plain)

                    Picker(String(localized: "workout.log.pr.unit", defaultValue: "Einheit"), selection: $viewModel.prUnit) {
                        Text("kg").tag("kg")
                        Text("lbs").tag("lbs")
                        Text("km").tag("km")
                        Text("min").tag("min")
                        Text("Reps").tag("reps")
                    }
                    .pickerStyle(.segmented)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(20)
        .modifier(WorkoutGlassSurface(cornerRadius: 28))
        .animation(.smooth, value: viewModel.isPR)
    }

    private var feelSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "workout.log.feel.question", defaultValue: "Wie fühlst du dich?"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(WorkoutFeel.allCases) { feel in
                        feelChip(feel)
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var heroTipSection: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            selectedPhase.accentColor.opacity(0.32),
                            selectedPhase.secondaryColor.opacity(0.12),
                            Color.black.opacity(0.22),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(height: 200)

            VStack(alignment: .leading, spacing: 8) {
                Text(String(localized: "today.gymTip", defaultValue: "Gym-Tipp"))
                    .font(.caption.weight(.bold))
                    .tracking(1.3)
                    .foregroundStyle(.white.opacity(0.75))

                Text(selectedPhase.gymTip)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.white.opacity(0.92))
                    .italic()
            }
            .padding(22)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(String(localized: "workout.log.notes", defaultValue: "Notizen"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            TextField(
                String(localized: "workout.log.notesPlaceholder", defaultValue: "Notizen"),
                text: $viewModel.notes,
                axis: .vertical
            )
            .lineLimit(3...6)
            .padding(18)
            .modifier(WorkoutGlassSurface(cornerRadius: 28))
        }
    }

    private var footer: some View {
        VStack(spacing: 10) {
            Button {
                do {
                    isSaving = true
                    defer { isSaving = false }

                    try viewModel.save(
                        modelContext: modelContext,
                        settings: settings,
                        records: records
                    )
                    dismiss()
                } catch {
                    AppDesign.Haptics.error()
                }
            } label: {
                HStack(spacing: 10) {
                    Text(String(localized: "workout.log.save", defaultValue: "Training speichern"))
                        .font(.headline.weight(.bold))

                    if isSaving {
                        ProgressView()
                            .tint(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
            }
            .disabled(isSaving)
            .modifier(WorkoutPrimaryButtonStyle(accent: selectedPhase.accentColor, isDisabled: isSaving))
        }
        .padding(.horizontal, AppDesign.Spacing.screenPadding)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .background(.ultraThinMaterial)
    }

    private var phaseWorkoutHeadline: String {
        switch selectedPhase {
        case .menstruation:
            return String(localized: "workout.log.phase.menstruation", defaultValue: "Sanft & bewusst")
        case .follicular:
            return String(localized: "workout.log.phase.follicular", defaultValue: "Aufbau & Energie")
        case .ovulation:
            return String(localized: "workout.log.phase.ovulation", defaultValue: "Power & Fokus")
        case .luteal:
            return String(localized: "workout.log.phase.luteal", defaultValue: "Kontrolle & Balance")
        }
    }

    private func workoutTypeCard(_ type: WorkoutType) -> some View {
        let isSelected = viewModel.selectedType == type

        return Button {
            viewModel.selectedType = type
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(type.emoji)
                        .font(.system(size: isSelected ? 36 : 30))
                    Spacer()
                }

                Spacer(minLength: 0)

                Text(type.localizedName)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(isSelected ? selectedPhase.accentColor : .primary)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, minHeight: 136, alignment: .leading)
            .padding(18)
            .background(
                isSelected ? selectedPhase.accentColor.opacity(0.12) : Color.white.opacity(0.03),
                in: RoundedRectangle(cornerRadius: 28, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .strokeBorder(
                        isSelected ? selectedPhase.accentColor.opacity(0.35) : Color.white.opacity(0.08),
                        lineWidth: 1
                    )
            )
        }
        .modifier(WorkoutGlassSurface(cornerRadius: 28))
        .buttonStyle(.plain)
    }

    private func feelChip(_ feel: WorkoutFeel) -> some View {
        let isSelected = viewModel.feel == feel

        return Button {
            viewModel.feel = feel
        } label: {
            Text(feel.localizedName)
                .font(.subheadline.weight(isSelected ? .bold : .medium))
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(
                    isSelected ? selectedPhase.accentColor.opacity(0.14) : Color.white.opacity(0.06),
                    in: Capsule()
                )
                .overlay(
                    Capsule()
                        .strokeBorder(
                            isSelected ? selectedPhase.accentColor.opacity(0.4) : Color.white.opacity(0.08),
                            lineWidth: 1
                        )
                )
                .foregroundStyle(isSelected ? selectedPhase.accentColor : .primary.opacity(0.7))
        }
        .buttonStyle(.plain)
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

private struct WorkoutGlassSurface: ViewModifier {
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .glassEffect(
                    .regular.tint(.white.opacity(0.04)).interactive(),
                    in: .rect(cornerRadius: cornerRadius)
                )
        } else {
            content
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                )
        }
    }
}

private struct WorkoutPrimaryButtonStyle: ViewModifier {
    let accent: Color
    let isDisabled: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .foregroundStyle(isDisabled ? .secondary : .primary)
                .glassEffect(
                    .regular.tint(isDisabled ? .white.opacity(0.06) : accent.opacity(0.28)).interactive(!isDisabled),
                    in: .capsule
                )
        } else {
            content
                .background(
                    LinearGradient(
                        colors: isDisabled ? [Color.secondary.opacity(0.4), Color.secondary.opacity(0.3)] : [accent, accent.opacity(0.72)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    in: Capsule()
                )
                .foregroundStyle(.white)
        }
    }
}

private extension View {
    @ViewBuilder
    func ifAvailableiOS26Workout<Modified: View>(
        @ViewBuilder _ transform: (Self) -> Modified
    ) -> some View {
        if #available(iOS 26, *) {
            transform(self)
        } else {
            self
        }
    }
}
