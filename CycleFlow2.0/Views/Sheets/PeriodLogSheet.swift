import SwiftUI

struct PeriodLogSheet: View {
    @Environment(\.dismiss) private var dismiss

    let makeDraft: () -> PeriodLogDraft
    let onSave: @MainActor (PeriodLogDraft) async throws -> Void
    let suggestedSymptoms: Set<Symptom>

    @State private var draft = PeriodLogDraft()
    @State private var isSaving = false
    @State private var displayedMonth = Date()

    private let symptomColumns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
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
        NavigationStack {
            ZStack {
                backgroundLayer

                ScrollView {
                    VStack(spacing: 24) {
                        headerSection
                        calendarSection
                        flowSection
                        symptomsSection
                        detailsSection
                    }
                    .padding(.horizontal, AppDesign.Spacing.screenPadding)
                    .padding(.top, 8)
                    .padding(.bottom, 150)
                }
                .scrollIndicators(.hidden)
                .ifAvailableiOS26 { view in
                    view.scrollEdgeEffectStyle(.soft, for: .top)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                footer
            }
            .presentationBackground(.clear)
        }
        .onAppear {
            draft = makeDraft()
            displayedMonth = draft.date
        }
    }

    private var backgroundLayer: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.15, green: 0.08, blue: 0.10),
                    AppDesign.Palette.screenBackground,
                    Color(red: 0.84, green: 0.23, blue: 0.32).opacity(0.18),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(Color(red: 0.84, green: 0.23, blue: 0.32).opacity(0.18))
                .frame(width: 280, height: 280)
                .blur(radius: 70)
                .offset(x: 150, y: -180)

            Circle()
                .fill(Color(red: 1.0, green: 0.70, blue: 0.76).opacity(0.18))
                .frame(width: 340, height: 340)
                .blur(radius: 100)
                .offset(x: -160, y: 300)
        }
    }

    private var headerSection: some View {
        HStack(alignment: .center) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.headline.weight(.bold))
                    .frame(width: 42, height: 42)
                    .foregroundStyle(periodAccent)
            }
            .modifier(PeriodGlassSurface(cornerRadius: 21))
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "common.close", defaultValue: "Schließen"))

            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "sheet.log.title", defaultValue: "Periode eintragen"))
                    .font(.title3.weight(.bold))
            }

            Spacer()
        }
    }

    private var calendarSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .lastTextBaseline) {
                Text(displayedMonth.formatted(.dateTime.month(.wide).year()))
                    .font(.title2.weight(.bold))
                Spacer()
            }

            DatePicker(
                String(localized: "sheet.log.date", defaultValue: "Datum"),
                selection: $draft.date,
                in: ...Date(),
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .labelsHidden()
            .tint(periodAccent)
            .onChange(of: draft.date) { _, newValue in
                displayedMonth = newValue
            }
        }
        .padding(20)
        .modifier(PeriodGlassSurface(cornerRadius: 30))
    }

    private var flowSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "sheet.log.flow", defaultValue: "Blutungsstärke"))
                .font(.title3.weight(.bold))

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(FlowIntensity.allCases) { intensity in
                        FlowIntensityOptionCard(
                            intensity: intensity,
                            isSelected: draft.flow == intensity,
                            accent: periodAccent,
                            icon: { isSelected in
                                flowIcon(for: intensity, isSelected: isSelected)
                            },
                            action: {
                            draft.flow = intensity
                            }
                        )
                    }
                }
            }
        }
        .padding(20)
        .modifier(PeriodGlassSurface(cornerRadius: 30))
    }

    private var symptomsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(String(localized: "sheet.log.symptoms", defaultValue: "Symptome"))
                    .font(.title3.weight(.bold))

                Spacer()

                Text(String(localized: "sheet.optional", defaultValue: "Optional"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            LazyVGrid(columns: symptomColumns, spacing: 12) {
                ForEach(Symptom.allCases) { symptom in
                    symptomCard(symptom)
                }

                VStack(alignment: .leading, spacing: 12) {
                    if let tipText = symptomTipText {
                        HStack(spacing: 8) {
                            Image(systemName: "sparkles")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(periodAccent)

                            Text(tipText)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(periodAccent.opacity(0.85))
                        }
                    }

                    TextField(
                        String(localized: "sheet.log.notesPlaceholder", defaultValue: "Was ist heute wichtig?"),
                        text: $draft.notes,
                        axis: .vertical
                    )
                    .lineLimit(3...6)
                    .textFieldStyle(.plain)
                    .foregroundStyle(.primary)
                }
                .frame(maxWidth: .infinity, minHeight: 120, alignment: .topLeading)
                .padding(18)
                .modifier(PeriodGlassSurface(cornerRadius: 26))
                .gridCellColumns(2)
            }
        }
    }

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "sheet.log.mood", defaultValue: "Stimmung & Energie"))
                .font(.title3.weight(.bold))

            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(String(localized: "sheet.log.mood", defaultValue: "Stimmung"))
                        .font(.subheadline.weight(.semibold))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            moodChip(nil, title: String(localized: "calendar.detail.noMood", defaultValue: "Keine"))

                            ForEach(Mood.allCases) { mood in
                                moodChip(mood, title: mood.localizedName)
                            }
                        }
                    }
                }

                Divider()

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(String(localized: "sheet.log.energy", defaultValue: "Energielevel"))
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text("\(draft.energyLevel)/5")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.08), in: Capsule())
                    }

                    Slider(
                        value: Binding(
                            get: { Double(draft.energyLevel) },
                            set: { draft.energyLevel = Int($0.rounded()) }
                        ),
                        in: 1...5,
                        step: 1
                    )
                    .tint(periodAccent)
                    .accessibilityLabel(String(localized: "sheet.log.energy", defaultValue: "Energielevel"))
                    .accessibilityValue("\(draft.energyLevel) von 5")
                }
            }
            .padding(20)
            .modifier(PeriodGlassSurface(cornerRadius: 30))
        }
    }

    private var footer: some View {
        VStack(spacing: 10) {
            Button {
                Task { @MainActor in
                    isSaving = true
                    defer { isSaving = false }

                    do {
                        try await onSave(draft)
                        dismiss()
                    } catch {
                        AppDesign.Haptics.error()
                    }
                }
            } label: {
                HStack(spacing: 10) {
                    Text(String(localized: "sheet.log.save", defaultValue: "Speichern"))
                        .font(.headline.weight(.bold))

                    if isSaving {
                        ProgressView()
                            .tint(.white)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
            }
            .disabled(isSaving || draft.flow == nil)
            .modifier(PeriodPrimaryButtonStyle(accent: periodAccent, isDisabled: isSaving || draft.flow == nil))

            Text(String(localized: "period.log.privacy", defaultValue: "Deine Daten bleiben verschluesselt und werden nur fuer deine persoenlichen Zyklus-Eintraege verwendet."))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
        }
        .padding(.horizontal, AppDesign.Spacing.screenPadding)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .background(.ultraThinMaterial)
    }

    private var periodAccent: Color {
        Color(red: 0.84, green: 0.23, blue: 0.32)
    }

    private var symptomTipText: String? {
        if draft.symptoms.contains(.cramps) {
            return String(localized: "period.log.tip.cramps", defaultValue: "CycleFlow Tipp: Viel trinken und Waerme koennen heute bei Kraempfen helfen.")
        }

        if let suggested = suggestedSymptoms.first {
            return "\(String(localized: "sheet.log.symptoms.suggested", defaultValue: "Oft bei dir")): \(suggested.localizedName)"
        }

        return nil
    }

    @ViewBuilder
    private func flowIcon(for intensity: FlowIntensity, isSelected: Bool) -> some View {
        let color = isSelected ? periodAccent : Color.secondary

        switch intensity {
        case .spotting:
            Image(systemName: "drop")
                .font(.title2.weight(.semibold))
                .foregroundStyle(color)
        case .light:
            Image(systemName: "drop.fill")
                .font(.title2.weight(.semibold))
                .foregroundStyle(color)
        case .medium:
            HStack(spacing: -4) {
                Image(systemName: "drop.fill")
                Image(systemName: "drop.fill")
            }
            .font(.title3.weight(.semibold))
            .foregroundStyle(color)
        case .heavy:
            HStack(spacing: -5) {
                Image(systemName: "drop.fill")
                Image(systemName: "drop.fill")
                Image(systemName: "drop.fill")
            }
            .font(.title3.weight(.semibold))
            .foregroundStyle(color)
        case .veryHeavy:
            HStack(spacing: -5) {
                Image(systemName: "drop.fill")
                Image(systemName: "drop.fill")
                Image(systemName: "drop.fill")
                Image(systemName: "drop.fill")
            }
            .font(.title3.weight(.semibold))
            .foregroundStyle(color)
        }
    }

    private func symptomCard(_ symptom: Symptom) -> some View {
        let isSelected = draft.symptoms.contains(symptom)
        let isSuggested = suggestedSymptoms.contains(symptom)

        return Button {
            if isSelected {
                draft.symptoms.remove(symptom)
            } else {
                draft.symptoms.insert(symptom)
            }
        } label: {
            VStack(alignment: .center, spacing: 12) {
                HStack {
                    Spacer()
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "plus.circle")
                        .font(.headline)
                        .foregroundStyle(isSelected ? periodAccent : .secondary.opacity(0.6))
                }

                ZStack {
                    Circle()
                        .fill((isSelected ? periodAccent : periodAccent.opacity(0.15)).opacity(isSelected ? 0.18 : 1))
                        .frame(width: 48, height: 48)

                    Image(systemName: symbolName(for: symptom))
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(isSelected ? periodAccent : periodAccent.opacity(0.85))
                }

                VStack(spacing: 6) {
                    Text(symptom.localizedName)
                        .font(.subheadline.weight(.semibold))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)

                    if isSuggested && isSelected == false {
                        Text(String(localized: "sheet.log.symptoms.suggested", defaultValue: "Oft bei dir"))
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(periodAccent.opacity(0.85))
                            .multilineTextAlignment(.center)
                    }
                }

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, minHeight: 140, alignment: .top)
            .padding(16)
            .background(
                isSelected ? periodAccent.opacity(0.12) : Color.white.opacity(0.03),
                in: RoundedRectangle(cornerRadius: 24, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(isSelected ? periodAccent.opacity(0.35) : Color.white.opacity(0.08), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private func moodChip(_ mood: Mood?, title: String) -> some View {
        let isSelected = draft.mood == mood

        return Button {
            draft.mood = mood
        } label: {
            Text(title)
                .font(.subheadline.weight(isSelected ? .bold : .medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    isSelected ? periodAccent.opacity(0.14) : Color.white.opacity(0.04),
                    in: Capsule()
                )
                .overlay(
                    Capsule()
                        .strokeBorder(isSelected ? periodAccent.opacity(0.4) : Color.white.opacity(0.08), lineWidth: 1)
                )
                .foregroundStyle(isSelected ? periodAccent : .primary)
        }
        .buttonStyle(.plain)
    }

    private func symbolName(for symptom: Symptom) -> String {
        switch symptom {
        case .cramps: return "waveform.path.ecg"
        case .bloating: return "drop.circle"
        case .headache: return "bolt.heart"
        case .backPain: return "figure.walk.motion"
        case .breastTenderness: return "heart.circle"
        case .fatigue: return "zzz"
        case .acne: return "sparkles"
        case .nausea: return "mouth"
        }
    }
}

private struct FlowIntensityOptionCard<Icon: View>: View {
    let intensity: FlowIntensity
    let isSelected: Bool
    let accent: Color
    let icon: (Bool) -> Icon
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                icon(isSelected)

                Text(intensity.localizedName)
                    .font(.caption.weight(isSelected ? .bold : .medium))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(isSelected ? accent : .primary)
            }
            .frame(minWidth: 104, idealWidth: nil, maxWidth: nil, minHeight: 110, idealHeight: nil, maxHeight: nil, alignment: .center)
            .padding(.horizontal, 8)
            .background(
                isSelected ? accent.opacity(0.14) : Color.white.opacity(0.03),
                in: RoundedRectangle(cornerRadius: 22, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(isSelected ? accent.opacity(0.45) : Color.white.opacity(0.08), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

private struct PeriodGlassSurface: ViewModifier {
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

private struct PeriodPrimaryButtonStyle: ViewModifier {
    let accent: Color
    let isDisabled: Bool

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .foregroundStyle(isDisabled ? .secondary : .primary)
                .glassEffect(
                    .regular.tint(isDisabled ? .white.opacity(0.06) : accent.opacity(0.30)).interactive(!isDisabled),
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
    func ifAvailableiOS26<Modified: View>(
        @ViewBuilder _ transform: (Self) -> Modified
    ) -> some View {
        if #available(iOS 26, *) {
            transform(self)
        } else {
            self
        }
    }
}
