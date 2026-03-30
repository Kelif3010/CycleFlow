import SwiftUI

struct MorningCheckinSheet: View {
    @Environment(\.dismiss) private var dismiss

    let phase: CyclePhase
    let onSave: @MainActor (MorningCheckinData) -> Void
    let onSkip: @MainActor () -> Void
    var targetDate: Date? = nil

    @State private var viewModel: MorningCheckinViewModel

    var sleepContext: DailyHealthContext? = nil

    @State private var sleepManualOverride = false
    @State private var sleepConfirmed = false
    @State private var energyManualOverride = false
    @State private var energyConfirmed = false
    @State private var stressManualOverride = false
    @State private var stressConfirmed = false

    init(
        phase: CyclePhase,
        onSave: @escaping @MainActor (MorningCheckinData) -> Void,
        onSkip: @escaping @MainActor () -> Void,
        targetDate: Date? = nil,
        sleepContext: DailyHealthContext? = nil
    ) {
        self.phase = phase
        self.onSave = onSave
        self.onSkip = onSkip
        self.targetDate = targetDate
        self.sleepContext = sleepContext
        if let date = targetDate {
            _viewModel = State(initialValue: MorningCheckinViewModel(date: date))
        } else {
            _viewModel = State(initialValue: MorningCheckinViewModel())
        }
    }

    private func suggestedSleepQuality(hours: Double) -> Int {
        switch hours {
        case ..<5:    return 1
        case 5..<6.5: return 2
        case 6.5..<7.5: return 3
        case 7.5..<8.5: return 4
        default:      return 5
        }
    }

    private func sleepVerdict(_ quality: Int) -> String {
        switch quality {
        case 1: return String(localized: "checkin.sleep.verdict.poor", defaultValue: "Wenig Schlaf")
        case 2: return String(localized: "checkin.sleep.verdict.low", defaultValue: "Etwas wenig")
        case 3: return String(localized: "checkin.sleep.verdict.ok", defaultValue: "Ok")
        case 4: return String(localized: "checkin.sleep.verdict.good", defaultValue: "Gut geschlafen")
        default: return String(localized: "checkin.sleep.verdict.great", defaultValue: "Super Nacht")
        }
    }

    // MARK: - Energy suggestion from HealthKit

    private func suggestedEnergyLevel(from ctx: DailyHealthContext) -> Int? {
        guard let hours = ctx.sleepDurationHours else { return nil }
        var level: Int
        switch hours {
        case ..<5:    level = 1
        case 5..<6:   level = 2
        case 6..<7:   level = 3
        case 7..<8.5: level = 4
        default:      level = 5
        }
        if let hrv = ctx.heartRateVariability {
            if hrv < 30 { level = max(1, level - 1) }
            else if hrv > 65 { level = min(5, level + 1) }
        }
        return level
    }

    private func energyVerdict(_ level: Int) -> String {
        switch level {
        case 1: return String(localized: "checkin.energy.verdict.low", defaultValue: "Niedrige Energie")
        case 2: return String(localized: "checkin.energy.verdict.tired", defaultValue: "Etwas müde")
        case 3: return String(localized: "checkin.energy.verdict.medium", defaultValue: "Mittlere Energie")
        case 4: return String(localized: "checkin.energy.verdict.good", defaultValue: "Gute Energie")
        default: return String(localized: "checkin.energy.verdict.great", defaultValue: "Voller Energie")
        }
    }

    private func energySignalText(from ctx: DailyHealthContext) -> String {
        var parts: [String] = []
        if let h = ctx.sleepDurationHours {
            let hours = Int(h)
            let mins = Int(((h - Double(hours)) * 60).rounded())
            parts.append("\(hours)h \(mins)m Schlaf")
        }
        if let hrv = ctx.heartRateVariability {
            parts.append("HRV \(Int(hrv.rounded())) ms")
        }
        return parts.joined(separator: " · ")
    }

    // MARK: - Stress suggestion from HRV

    private func suggestedStressLevel(from ctx: DailyHealthContext) -> Int? {
        guard let hrv = ctx.heartRateVariability else { return nil }
        switch hrv {
        case 65...:    return 1
        case 50..<65:  return 2
        case 38..<50:  return 3
        case 25..<38:  return 4
        default:       return 5
        }
    }

    private func stressVerdict(_ level: Int) -> String {
        switch level {
        case 1: return "Sehr entspannt"
        case 2: return "Ruhig"
        case 3: return "Mittleres Niveau"
        case 4: return "Erhöht"
        default: return "Hoher Stress"
        }
    }

    // MARK: - Shared suggestion card

    private func healthSuggestionCard(
        signalText: String,
        verdictLabel: String,
        isConfirmed: Bool,
        onConfirm: @escaping () -> Void,
        onAdjust: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "heart.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.red.opacity(0.7))
                Text(signalText)
                    .font(.subheadline.weight(.bold))
            }
            Text(verdictLabel)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(phase.accentColor)

            Text(String(localized: "checkin.sleep.confirm.question", defaultValue: "Empfindest du das auch so?"))
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Button { onConfirm() } label: {
                    HStack(spacing: 6) {
                        if isConfirmed {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 14, weight: .bold))
                        }
                        Text(isConfirmed
                             ? String(localized: "checkin.confirm.done", defaultValue: "Bestätigt")
                             : String(localized: "checkin.sleep.confirm.yes", defaultValue: "Ja, passt"))
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(isConfirmed ? .white : phase.accentColor)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        isConfirmed ? phase.accentColor : phase.accentColor.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                    )
                }
                .buttonStyle(.plain)
                .animation(.easeInOut(duration: 0.2), value: isConfirmed)

                Button { onAdjust() } label: {
                    Text(String(localized: "checkin.sleep.confirm.adjust", defaultValue: "Anpassen"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private let moodOptions: [(mood: Mood, emoji: String)] = [
        (.happy, "😊"),
        (.calm, "😌"),
        (.sensitive, "🥱"),
        (.irritable, "😤"),
        (.sad, "😢"),
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                backgroundLayer

                ScrollView {
                    VStack(spacing: 22) {
                        headerSection
                        physicalSection
                        mentalSection
                        trainingSection
                        noteSection
                    }
                    .padding(.horizontal, AppDesign.Spacing.screenPadding)
                    .padding(.top, 18)
                    .padding(.bottom, 140)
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
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private var backgroundLayer: some View {
        ZStack {
            LinearGradient(
                colors: [
                    phase.secondaryColor.opacity(0.9),
                    AppDesign.Palette.screenBackground,
                    phase.accentColor.opacity(0.16),
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            Circle()
                .fill(phase.accentColor.opacity(0.18))
                .frame(width: 280, height: 280)
                .blur(radius: 60)
                .offset(x: 140, y: -180)

            Circle()
                .fill(phase.secondaryColor.opacity(0.5))
                .frame(width: 320, height: 320)
                .blur(radius: 90)
                .offset(x: -160, y: 260)
        }
    }

    private var headerSection: some View {
        VStack(spacing: 12) {
            Text(phase.localizedName.uppercased())
                .font(.caption.weight(.bold))
                .tracking(1.5)
                .foregroundStyle(phase.accentColor)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .modifier(CheckinGlassSurface(cornerRadius: 18))

            VStack(spacing: 6) {
                Text(String(localized: "checkin.title", defaultValue: "Wie geht es dir heute?"))
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)

                Text(String(localized: "checkin.hero.subtitle", defaultValue: "Nimm dir einen Moment fuer deinen taeglichen Check-in."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private let checkinSymptoms: [(symptom: Symptom, label: String, icon: String)] = [
        (.cramps, String(localized: "symptom.cramps.short", defaultValue: "Krämpfe"), "bolt.fill"),
        (.headache, String(localized: "symptom.headache.short", defaultValue: "Kopfschmerz"), "brain"),
        (.bloating, String(localized: "symptom.bloating.short", defaultValue: "Bloating"), "drop.fill"),
    ]

    private var physicalSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(
                title: String(localized: "checkin.section.physical", defaultValue: "Koerperlich"),
                systemImage: "heart.fill"
            )

            // Energy: smart suggestion or manual slider
            if let ctx = sleepContext,
               let suggested = suggestedEnergyLevel(from: ctx),
               !energyManualOverride {
                VStack(alignment: .leading, spacing: 14) {
                    Text(String(localized: "checkin.energy.inline", defaultValue: "Energie"))
                        .font(.subheadline.weight(.semibold))
                    healthSuggestionCard(
                        signalText: energySignalText(from: ctx),
                        verdictLabel: energyVerdict(suggested),
                        isConfirmed: energyConfirmed,
                        onConfirm: {
                            viewModel.energyLevel = suggested
                            energyConfirmed = true
                        },
                        onAdjust: {
                            viewModel.energyLevel = suggested
                            energyManualOverride = true
                        }
                    )
                }
                .padding(18)
                .modifier(CheckinGlassSurface(cornerRadius: 28))
            } else {
                sliderCard(
                    title: String(localized: "checkin.energy.inline", defaultValue: "Energie"),
                    valueText: "\(viewModel.energyLevel)/5",
                    labels: [
                        String(localized: "checkin.scale.low", defaultValue: "Niedrig"),
                        String(localized: "checkin.scale.medium", defaultValue: "Mittel"),
                        String(localized: "checkin.scale.high", defaultValue: "Hoch"),
                    ],
                    value: Binding(
                        get: { Double(viewModel.energyLevel) },
                        set: { viewModel.energyLevel = Int($0.rounded()) }
                    ),
                    range: 1...5
                )
            }

            sliderCard(
                title: String(localized: "checkin.pain.inline", defaultValue: "Schmerzintensitaet"),
                valueText: "\(viewModel.painLevel)/5",
                labels: [
                    String(localized: "checkin.pain.none", defaultValue: "Keine"),
                    String(localized: "checkin.scale.medium", defaultValue: "Mittel"),
                    String(localized: "checkin.pain.strong", defaultValue: "Stark"),
                ],
                value: Binding(
                    get: { Double(viewModel.painLevel) },
                    set: { viewModel.painLevel = Int($0.rounded()) }
                ),
                range: 0...5
            )

            VStack(alignment: .leading, spacing: 14) {
                Text(String(localized: "checkin.symptoms.inline", defaultValue: "Symptome heute"))
                    .font(.subheadline.weight(.semibold))

                HStack(spacing: 10) {
                    ForEach(checkinSymptoms, id: \.symptom) { item in
                        let isSelected = viewModel.selectedSymptoms.contains(item.symptom)
                        Button {
                            if isSelected {
                                viewModel.selectedSymptoms.remove(item.symptom)
                            } else {
                                viewModel.selectedSymptoms.insert(item.symptom)
                            }
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: item.icon)
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(isSelected ? phase.accentColor : .secondary)
                                Text(item.label)
                                    .font(.caption.weight(isSelected ? .bold : .medium))
                                    .foregroundStyle(isSelected ? phase.accentColor : .secondary)
                            }
                            .frame(maxWidth: .infinity, minHeight: 76)
                            .background(
                                isSelected ? phase.accentColor.opacity(0.14) : Color.white.opacity(0.04),
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(
                                        isSelected ? phase.accentColor.opacity(0.45) : Color.white.opacity(0.08),
                                        lineWidth: 1
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(18)
            .modifier(CheckinGlassSurface(cornerRadius: 28))

            VStack(alignment: .leading, spacing: 14) {
                Text(String(localized: "checkin.sleep.inline", defaultValue: "Schlafqualität"))
                    .font(.subheadline.weight(.semibold))

                if let ctx = sleepContext,
                   let hours = ctx.sleepDurationHours,
                   !sleepManualOverride {
                    // Smart suggestion from HealthKit
                    let suggested = suggestedSleepQuality(hours: hours)
                    let h = Int(hours)
                    let m = Int(((hours - Double(h)) * 60).rounded())
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "heart.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.red.opacity(0.7))
                            Text("\(h)h \(m)m")
                                .font(.subheadline.weight(.bold))
                            if let bed = ctx.sleepStartDate, let wake = ctx.wakeUpDate {
                                Text("·")
                                    .foregroundStyle(.secondary)
                                Text(bed.formatted(date: .omitted, time: .shortened) + " → " + wake.formatted(date: .omitted, time: .shortened))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Text(sleepVerdict(suggested))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(phase.accentColor)

                        Text(String(localized: "checkin.sleep.confirm.question", defaultValue: "Empfindest du das auch so?"))
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 10) {
                            Button {
                                viewModel.sleepQuality = suggested
                                sleepConfirmed = true
                            } label: {
                                HStack(spacing: 6) {
                                    if sleepConfirmed {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 14, weight: .bold))
                                    }
                                    Text(sleepConfirmed
                                         ? String(localized: "checkin.confirm.done", defaultValue: "Bestätigt")
                                         : String(localized: "checkin.sleep.confirm.yes", defaultValue: "Ja, passt"))
                                        .font(.subheadline.weight(.semibold))
                                }
                                .foregroundStyle(sleepConfirmed ? .white : phase.accentColor)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(
                                    sleepConfirmed ? phase.accentColor : phase.accentColor.opacity(0.12),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                            .animation(.easeInOut(duration: 0.2), value: sleepConfirmed)

                            Button {
                                viewModel.sleepQuality = suggested
                                sleepManualOverride = true
                            } label: {
                                Text(String(localized: "checkin.sleep.confirm.adjust", defaultValue: "Anpassen"))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else {
                    // Manual picker (no HealthKit data or user chose to adjust)
                    HStack(spacing: 10) {
                        ForEach(1...5, id: \.self) { level in
                            let isSelected = viewModel.sleepQuality == level
                            Button {
                                viewModel.sleepQuality = level
                            } label: {
                                Image(systemName: "bed.double.fill")
                                    .font(.title2.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .foregroundStyle(isSelected ? phase.accentColor : .secondary)
                                    .background(
                                        isSelected ? phase.accentColor.opacity(0.14) : Color.clear,
                                        in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(18)
            .modifier(CheckinGlassSurface(cornerRadius: 28))
        }
    }

    private var mentalSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(
                title: String(localized: "checkin.section.mental", defaultValue: "Mental"),
                systemImage: "brain.head.profile"
            )

            VStack(alignment: .leading, spacing: 14) {
                Text(String(localized: "checkin.mood.inline", defaultValue: "Stimmung"))
                    .font(.subheadline.weight(.semibold))

                HStack(spacing: 10) {
                    ForEach(moodOptions, id: \.mood.id) { option in
                        let isSelected = viewModel.selectedMood == option.mood
                        Button {
                            viewModel.selectedMood = option.mood
                        } label: {
                            VStack(spacing: 8) {
                                Text(option.emoji)
                                    .font(.system(size: 28))
                                Text(option.mood.localizedName)
                                    .font(.caption.weight(isSelected ? .bold : .medium))
                                    .multilineTextAlignment(.center)
                                    .lineLimit(2)
                                    .foregroundStyle(isSelected ? phase.accentColor : .secondary)
                            }
                            .frame(maxWidth: .infinity, minHeight: 92)
                            .padding(.horizontal, 6)
                            .background(
                                isSelected ? phase.accentColor.opacity(0.16) : Color.white.opacity(0.04),
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .strokeBorder(
                                        isSelected ? phase.accentColor.opacity(0.45) : Color.white.opacity(0.08),
                                        lineWidth: 1
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(18)
            .modifier(CheckinGlassSurface(cornerRadius: 28))

            // Stress: smart suggestion from HRV or manual slider
            if let ctx = sleepContext,
               let suggested = suggestedStressLevel(from: ctx),
               !stressManualOverride {
                VStack(alignment: .leading, spacing: 14) {
                    Text(String(localized: "checkin.stress.inline", defaultValue: "Stress-Level"))
                        .font(.subheadline.weight(.semibold))
                    healthSuggestionCard(
                        signalText: ctx.heartRateVariability.map { "HRV \(Int($0.rounded())) ms" } ?? "Apple Health",
                        verdictLabel: stressVerdict(suggested),
                        isConfirmed: stressConfirmed,
                        onConfirm: {
                            viewModel.stressLevel = suggested
                            stressConfirmed = true
                        },
                        onAdjust: {
                            viewModel.stressLevel = suggested
                            stressManualOverride = true
                        }
                    )
                }
                .padding(18)
                .modifier(CheckinGlassSurface(cornerRadius: 28))
            } else {
                sliderCard(
                    title: String(localized: "checkin.stress.inline", defaultValue: "Stress-Level"),
                    valueText: "\(viewModel.stressLevel)/5",
                    labels: [
                        String(localized: "checkin.stress.low", defaultValue: "Ruhe"),
                        String(localized: "checkin.scale.medium", defaultValue: "Mittel"),
                        String(localized: "checkin.stress.high", defaultValue: "Hoch"),
                    ],
                    value: Binding(
                        get: { Double(viewModel.stressLevel) },
                        set: { viewModel.stressLevel = Int($0.rounded()) }
                    ),
                    range: 1...5
                )
            }
        }
    }

    private var trainingSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(
                title: String(localized: "checkin.section.training", defaultValue: "Training"),
                systemImage: "figure.strengthtraining.traditional"
            )

            VStack(alignment: .leading, spacing: 14) {
                Text(String(localized: "checkin.readiness.inline", defaultValue: "Trainingsbereitschaft"))
                    .font(.subheadline.weight(.semibold))

                HStack(spacing: 12) {
                    readinessButton(level: .high, title: String(localized: "confidence.high", defaultValue: "Hoch"), color: .green)
                    readinessButton(level: .medium, title: String(localized: "confidence.medium", defaultValue: "Mittel"), color: .orange)
                    readinessButton(level: .low, title: String(localized: "confidence.low", defaultValue: "Niedrig"), color: .red)
                }
            }
            .padding(18)
            .modifier(CheckinGlassSurface(cornerRadius: 28))
        }
    }

    private var noteSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader(
                title: String(localized: "checkin.note.label", defaultValue: "Notiz"),
                systemImage: "square.and.pencil"
            )

            TextField(
                String(localized: "checkin.note.placeholder", defaultValue: "Kurze Notiz zu heute..."),
                text: $viewModel.note,
                axis: .vertical
            )
            .lineLimit(3...6)
            .padding(18)
            .modifier(CheckinGlassSurface(cornerRadius: 28))
        }
    }

    private var footer: some View {
        VStack(spacing: 10) {
            Button {
                viewModel.save()
                let data = MorningCheckinData(
                    energyLevel: viewModel.energyLevel,
                    motivationLevel: viewModel.motivationLevel,
                    hasPain: viewModel.painLevel > 0,
                    note: viewModel.note,
                    painLevel: viewModel.painLevel,
                    sleepQuality: viewModel.sleepQuality,
                    mood: viewModel.selectedMood,
                    stressLevel: viewModel.stressLevel,
                    readiness: viewModel.readinessLevel,
                    symptoms: viewModel.selectedSymptoms
                )
                onSave(data)
                dismiss()
            } label: {
                Text(String(localized: "checkin.save", defaultValue: "Speichern"))
                    .font(.headline.weight(.bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
            }
            .modifier(CheckinPrimaryButtonStyle(phaseColor: phase.accentColor))

            Button {
                onSkip()
                dismiss()
            } label: {
                Text(String(localized: "common.cancel", defaultValue: "Abbrechen"))
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, AppDesign.Spacing.screenPadding)
        .padding(.top, 12)
        .padding(.bottom, 16)
        .background(.ultraThinMaterial)
    }

    private func sectionHeader(title: String, systemImage: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.headline.weight(.bold))
                .foregroundStyle(phase.accentColor)
            Text(title)
                .font(.title3.weight(.bold))
        }
    }

    private func sliderCard(
        title: String,
        valueText: String,
        labels: [String],
        value: Binding<Double>,
        range: ClosedRange<Double>
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(valueText)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.08), in: Capsule())
            }

            Slider(value: value, in: range, step: 1)
                .tint(phase.accentColor)

            HStack {
                Text(labels[0])
                Spacer()
                Text(labels[1])
                Spacer()
                Text(labels[2])
            }
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
        }
        .padding(18)
        .modifier(CheckinGlassSurface(cornerRadius: 28))
    }

    private func readinessButton(level: ConfidenceLevel, title: String, color: Color) -> some View {
        let isSelected = viewModel.readinessLevel == level

        return Button {
            viewModel.readinessLevel = level
            switch level {
            case .high:
                viewModel.motivationLevel = 3
            case .medium:
                viewModel.motivationLevel = 2
            case .low:
                viewModel.motivationLevel = 1
            }
        } label: {
            VStack(spacing: 10) {
                Circle()
                    .fill(color)
                    .frame(width: 14, height: 14)
                    .shadow(color: color.opacity(0.45), radius: 8)

                Text(title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(isSelected ? .primary : .secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(
                isSelected ? color.opacity(0.14) : Color.white.opacity(0.04),
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(isSelected ? color.opacity(0.45) : Color.white.opacity(0.08), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

private struct CheckinGlassSurface: ViewModifier {
    let cornerRadius: CGFloat

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .glassEffect(.regular.tint(.white.opacity(0.05)).interactive(), in: .rect(cornerRadius: cornerRadius))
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

private struct CheckinPrimaryButtonStyle: ViewModifier {
    let phaseColor: Color

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .foregroundStyle(.primary)
                .glassEffect(.regular.tint(phaseColor.opacity(0.28)).interactive(), in: .capsule)
        } else {
            content
                .background(
                    LinearGradient(
                        colors: [phaseColor, phaseColor.opacity(0.7)],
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
