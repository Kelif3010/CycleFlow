import SwiftData
import SwiftUI
import UIKit

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL

    let appViewModel: AppViewModel
    let settings: CycleSettings
    let records: [CycleRecord]

    @State private var viewModel: OnboardingViewModel
    @State private var healthKitManager = HealthKitManager()

    init(appViewModel: AppViewModel, settings: CycleSettings, records: [CycleRecord]) {
        self.appViewModel = appViewModel
        self.settings = settings
        self.records = records
        _viewModel = State(initialValue: OnboardingViewModel(settings: settings))
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                AnimatedPhaseBackground(phase: backgroundPhase)

                VStack(alignment: .leading, spacing: 20) {
                    progressBar
                    ScrollView {
                        currentStepView
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 4)
                            .padding(.bottom, 200)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .scrollIndicators(.hidden)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)

                bottomActions
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
            }
            .navigationBarBackButtonHidden(true)
        }
        .task {
            healthKitManager.refreshAuthorizationState()
            if healthKitManager.authorizationState == .authorized {
                viewModel.wantsHealthSync = true
            }
        }
    }

    private var backgroundPhase: CyclePhase {
        switch viewModel.currentStep {
        case .preview, .celebration:
            viewModel.previewSnapshot.phase
        default:
            viewModel.currentStep.phase
        }
    }

    // MARK: - Progress Bar (nur Balken, kein Schrittzähler)

    private var progressBar: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.white.opacity(0.15))
                Capsule()
                    .fill(backgroundPhase.accentColor)
                    .frame(width: proxy.size.width * viewModel.progressValue)
                    .animation(.spring(response: 0.45, dampingFraction: 0.8), value: viewModel.progressValue)
            }
        }
        .frame(height: 4)
        .accessibilityLabel(String(localized: "onboarding.progress.accessibility.label", defaultValue: "Fortschritt"))
        .accessibilityValue(
            String(
                format: String(localized: "onboarding.progress.accessibility.value", defaultValue: "Schritt %@ von %@"),
                "\(viewModel.currentStep.rawValue + 1)",
                "\(OnboardingViewModel.Step.allCases.count)"
            )
        )
    }

    // MARK: - Step Views

    @ViewBuilder
    private var currentStepView: some View {
        switch viewModel.currentStep {
        case .welcome:
            WelcomeOnboardingStep()
        case .setup:
            SetupOnboardingStep(
                knowsCycleLength: viewModel.knowsCycleLength,
                cycleLength: viewModel.cycleLength,
                periodDuration: viewModel.periodDuration,
                onKnowledgeChange: viewModel.setKnowsCycleLength(_:),
                onCycleLengthChange: viewModel.updateCycleLength(_:),
                onPeriodDurationChange: viewModel.updatePeriodDuration(_:)
            )
        case .lastStart:
            LastStartOnboardingStep(lastPeriodStartDate: $viewModel.lastPeriodStartDate)
        case .health:
            HealthOnboardingStep(
                authorizationState: healthKitManager.authorizationState,
                isSyncEnabled: viewModel.wantsHealthSync,
                onConnect: requestHealthAuthorization,
                onOpenSettings: openAppSettings
            )
        case .preview:
            PreviewOnboardingStep(snapshot: viewModel.previewSnapshot)
        case .celebration:
            CelebrationOnboardingStep(snapshot: viewModel.previewSnapshot)
        case .trainingGoal:
            TrainingGoalOnboardingStep(selectedGoal: $viewModel.selectedTrainingGoal)
        }
    }

    // MARK: - Bottom Actions

    private var bottomActions: some View {
        VStack(spacing: 8) {
            Button(action: primaryAction) {
                Text(viewModel.continueTitle)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(backgroundPhase.accentColor, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .foregroundStyle(.white)
            }
            .sensoryFeedback(.selection, trigger: viewModel.currentStep.rawValue)

            if viewModel.currentStep == .trainingGoal {
                Button(action: completeOnboarding) {
                    Text(String(localized: "onboarding.skip", defaultValue: "Überspringen"))
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 12)
                }
            } else if !viewModel.isFirstStep {
                Button(action: viewModel.goToPreviousStep) {
                    Text(String(localized: "onboarding.back"))
                        .fontWeight(.medium)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 12)
                }
            }
        }
    }

    // MARK: - Actions

    private func primaryAction() {
        if viewModel.isLastStep {
            completeOnboarding()
        } else {
            viewModel.goToNextStep()
        }
    }

    private func completeOnboarding() {
        appViewModel.completeOnboarding(
            settings: settings,
            records: records,
            cycleLength: viewModel.cycleLengthValue,
            periodDuration: viewModel.periodDurationValue,
            lastPeriodStartDate: viewModel.lastPeriodStartDate,
            healthSyncEnabled: viewModel.wantsHealthSync,
            trainingGoal: viewModel.selectedTrainingGoal,
            modelContext: modelContext
        )
    }

    private func requestHealthAuthorization() {
        Task {
            await healthKitManager.requestAuthorizationIfNeeded()
            viewModel.wantsHealthSync = healthKitManager.authorizationState == .authorized
        }
    }

    private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}

// MARK: - Welcome Step

private struct WelcomeOnboardingStep: View {
    @State private var heroVisible = false
    @State private var cardsVisible = false

    private let highlights: [(icon: String, title: LocalizedStringKey, color: Color)] = [
        ("sparkles", "onboarding.welcome.highlight1", CyclePhase.ovulation.accentColor),
        ("chart.line.uptrend.xyaxis", "onboarding.welcome.highlight2", CyclePhase.follicular.accentColor),
        ("figure.strengthtraining.traditional", "onboarding.welcome.highlight3", CyclePhase.luteal.accentColor),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 32) {
            heroSection
            featureCards
        }
        .task {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.75)) {
                heroVisible = true
            }
            try? await Task.sleep(for: .milliseconds(180))
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                cardsVisible = true
            }
        }
    }

    private var heroSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            ZStack {
                Circle()
                    .fill(CyclePhase.follicular.accentColor.opacity(0.18))
                    .frame(width: 80, height: 80)
                    .blur(radius: 16)

                Image(systemName: "leaf.fill")
                    .font(.system(size: 38, weight: .medium))
                    .foregroundStyle(CyclePhase.follicular.accentColor)
                    .frame(width: 72, height: 72)
                    .background(
                        Circle().fill(CyclePhase.follicular.accentColor.opacity(0.13))
                    )
            }
            .scaleEffect(heroVisible ? 1 : 0.6)
            .opacity(heroVisible ? 1 : 0)

            VStack(alignment: .leading, spacing: 6) {
                Text(String(localized: "onboarding.welcome.title"))
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)

                Text(String(localized: "onboarding.welcome.body"))
                    .font(.title3.weight(.medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .opacity(heroVisible ? 1 : 0)
            .offset(y: heroVisible ? 0 : 12)
        }
    }

    private var featureCards: some View {
        VStack(spacing: 10) {
            ForEach(Array(highlights.enumerated()), id: \.offset) { item in
                HStack(spacing: 14) {
                    Image(systemName: item.element.icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(item.element.color)
                        .frame(width: 44, height: 44)
                        .background(
                            Circle().fill(item.element.color.opacity(0.14))
                        )

                    Text(item.element.title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)

                    Spacer()
                }
                .padding(16)
                .glassStyle(cornerRadius: 20)
                .opacity(cardsVisible ? 1 : 0)
                .offset(y: cardsVisible ? 0 : 18)
                .animation(
                    .spring(response: 0.5, dampingFraction: 0.8).delay(Double(item.offset) * 0.07),
                    value: cardsVisible
                )
            }
        }
    }
}

// MARK: - Setup Step

private struct SetupOnboardingStep: View {
    let knowsCycleLength: Bool
    let cycleLength: Int
    let periodDuration: Int
    let onKnowledgeChange: (Bool) -> Void
    let onCycleLengthChange: (Int) -> Void
    let onPeriodDurationChange: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepHeader(
                title: String(localized: "onboarding.setup.title"),
                body: String(localized: "onboarding.setup.body")
            )

            knowledgeSection
            cycleLengthSection
            periodDurationCard
        }
    }

    private var knowledgeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(
                String(
                    localized: "onboarding.setup.knowsCycleLength",
                    defaultValue: "Kennst du deine Zykluslänge ungefähr?"
                )
            )
            .font(.headline)

            HStack(spacing: 10) {
                OnboardingChoiceButton(
                    title: String(localized: "onboarding.setup.knowsCycleLength.yes", defaultValue: "Ja"),
                    subtitle: String(localized: "onboarding.setup.knowsCycleLength.yesBody", defaultValue: "Ich stelle den Wert ein."),
                    systemImage: "checkmark.circle.fill",
                    isSelected: knowsCycleLength,
                    tint: CyclePhase.ovulation.accentColor,
                    action: { onKnowledgeChange(true) }
                )

                OnboardingChoiceButton(
                    title: String(localized: "onboarding.setup.knowsCycleLength.no", defaultValue: "Nein"),
                    subtitle: String(localized: "onboarding.setup.knowsCycleLength.noBody", defaultValue: "Starte mit 28 Tagen."),
                    systemImage: "arrow.trianglehead.clockwise",
                    isSelected: !knowsCycleLength,
                    tint: CyclePhase.follicular.accentColor,
                    action: { onKnowledgeChange(false) }
                )
            }
        }
        .padding(18)
        .glassStyle(cornerRadius: 24)
    }

    @ViewBuilder
    private var cycleLengthSection: some View {
        if knowsCycleLength {
            LargeStepperCard(
                title: String(localized: "onboarding.setup.cycleLength"),
                subtitle: String(
                    localized: "onboarding.setup.cycleLength.hint",
                    defaultValue: "Typische Länge, wenn du sie ungefähr kennst."
                ),
                value: cycleLength,
                unit: String(localized: "calendar.days", defaultValue: "Tage"),
                tint: CyclePhase.ovulation.accentColor,
                range: 21...45,
                onChange: onCycleLengthChange
            )
        } else {
            HStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(CyclePhase.follicular.accentColor)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(CyclePhase.follicular.accentColor.opacity(0.13)))

                VStack(alignment: .leading, spacing: 2) {
                    Text(
                        String(
                            localized: "onboarding.setup.defaultCycleLength.title",
                            defaultValue: "Wir starten mit 28 Tagen."
                        )
                    )
                    .font(.subheadline.weight(.semibold))
                    Text(
                        String(
                            localized: "onboarding.setup.defaultCycleLength.body",
                            defaultValue: "Du kannst das jederzeit in den Einstellungen anpassen."
                        )
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(16)
            .glassStyle(cornerRadius: 20)
        }
    }

    private var periodDurationCard: some View {
        LargeStepperCard(
            title: String(localized: "onboarding.setup.periodDuration"),
            subtitle: String(
                localized: "onboarding.setup.periodDuration.hint",
                defaultValue: "Eine Schätzung reicht. Du kannst das später ändern."
            ),
            value: periodDuration,
            unit: String(localized: "calendar.days", defaultValue: "Tage"),
            tint: CyclePhase.menstruation.accentColor,
            range: 1...min(14, cycleLength),
            onChange: onPeriodDurationChange
        )
    }
}

// MARK: - Large Stepper Card

private struct LargeStepperCard: View {
    let title: String
    let subtitle: String
    let value: Int
    let unit: String
    let tint: Color
    let range: ClosedRange<Int>
    let onChange: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack {
                Text("\(value)")
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .foregroundStyle(tint)
                    .contentTransition(.numericText())
                    .animation(.spring(response: 0.3, dampingFraction: 0.7), value: value)

                Text(unit)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)

                Spacer()

                HStack(spacing: 12) {
                    StepperButton(symbol: "minus", tint: tint, isEnabled: value > range.lowerBound) {
                        if value > range.lowerBound { onChange(value - 1) }
                    }
                    StepperButton(symbol: "plus", tint: tint, isEnabled: value < range.upperBound) {
                        if value < range.upperBound { onChange(value + 1) }
                    }
                }
            }
        }
        .padding(18)
        .glassStyle(cornerRadius: 24)
    }
}

private struct StepperButton: View {
    let symbol: String
    let tint: Color
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(isEnabled ? tint : Color.secondary.opacity(0.35))
                .frame(width: 48, height: 48)
                .background(
                    Circle().fill(isEnabled ? tint.opacity(0.13) : Color.secondary.opacity(0.07))
                )
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .sensoryFeedback(.selection, trigger: isEnabled)
    }
}

// MARK: - Last Start Step

private struct LastStartOnboardingStep: View {
    @Binding var lastPeriodStartDate: Date

    private let quickOptions: [(label: String, days: Int)] = [
        (String(localized: "onboarding.lastStart.quick.today", defaultValue: "Heute"), 0),
        (String(localized: "onboarding.lastStart.quick.3days", defaultValue: "Vor 3 T."), 3),
        (String(localized: "onboarding.lastStart.quick.1week", defaultValue: "Vor 1 Woche"), 7),
        (String(localized: "onboarding.lastStart.quick.2weeks", defaultValue: "Vor 2 Wochen"), 14),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepHeader(
                title: String(localized: "onboarding.lastStart.title"),
                body: String(localized: "onboarding.lastStart.body")
            )

            quickPickerRow
            calendarCard
        }
    }

    private var quickPickerRow: some View {
        HStack(spacing: 8) {
            ForEach(quickOptions, id: \.days) { option in
                let target = Calendar.current.date(byAdding: .day, value: -option.days, to: Date.now) ?? Date.now
                let isSelected = Calendar.current.isDate(lastPeriodStartDate, inSameDayAs: target)

                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        lastPeriodStartDate = target
                    }
                } label: {
                    Text(option.label)
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .foregroundStyle(isSelected ? .white : .primary)
                        .background(
                            Capsule().fill(isSelected ? CyclePhase.menstruation.accentColor : Color.primary.opacity(0.08))
                        )
                }
                .buttonStyle(.plain)
                .animation(.spring(response: 0.25, dampingFraction: 0.75), value: isSelected)
                .sensoryFeedback(.selection, trigger: isSelected)
            }
        }
    }

    private var calendarCard: some View {
        VStack(alignment: .leading, spacing: 4) {
            DatePicker(
                String(localized: "onboarding.lastStart.label"),
                selection: $lastPeriodStartDate,
                in: ...Date(),
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .tint(CyclePhase.menstruation.accentColor)
        }
        .padding(16)
        .glassStyle(cornerRadius: 26)
    }
}

// MARK: - Health Step

private struct HealthOnboardingStep: View {
    let authorizationState: HealthKitManager.AuthorizationState
    let isSyncEnabled: Bool
    let onConnect: () -> Void
    let onOpenSettings: () -> Void

    private struct HealthDataType: Identifiable {
        let id: String
        let symbol: String
        let title: String
        let detail: String
    }

    private var dataTypes: [HealthDataType] {
        [
            HealthDataType(
                id: "period",
                symbol: "drop.fill",
                title: String(localized: "onboarding.health.typePeriodTitle"),
                detail: String(localized: "onboarding.health.typePeriodBody")
            ),
            HealthDataType(
                id: "workout",
                symbol: "figure.run",
                title: String(localized: "onboarding.health.typeWorkoutTitle"),
                detail: String(localized: "onboarding.health.typeWorkoutBody")
            ),
            HealthDataType(
                id: "recovery",
                symbol: "moon.zzz.fill",
                title: String(localized: "onboarding.health.typeRecoveryTitle"),
                detail: String(localized: "onboarding.health.typeRecoveryBody")
            ),
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepHeader(
                title: String(localized: "onboarding.health.title"),
                body: String(localized: "onboarding.health.body")
            )

            mainCard
            statusCard
        }
    }

    private var mainCard: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(.red)
                    .frame(width: 50, height: 50)
                    .background(Circle().fill(Color.red.opacity(0.12)))

                VStack(alignment: .leading, spacing: 2) {
                    Text("Apple Health")
                        .font(.headline)
                    Text(String(localized: "onboarding.health.subtitle", defaultValue: "3 Datenbereiche"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            Divider()

            VStack(spacing: 12) {
                ForEach(dataTypes) { type in
                    HStack(spacing: 12) {
                        Image(systemName: type.symbol)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(CyclePhase.follicular.accentColor)
                            .frame(width: 30, height: 30)
                            .background(Circle().fill(CyclePhase.follicular.accentColor.opacity(0.12)))

                        VStack(alignment: .leading, spacing: 1) {
                            Text(type.title)
                                .font(.subheadline.weight(.semibold))
                            Text(type.detail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
        }
        .padding(18)
        .glassStyle(cornerRadius: 26)
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                Text(statusTitle)
                    .font(.subheadline.weight(.semibold))
            }

            Text(statusBody)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if authorizationState == .unknown {
                Button(String(localized: "onboarding.health.connect")) {
                    onConnect()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(CyclePhase.follicular.accentColor)
                .padding(.top, 2)
            } else if authorizationState == .denied {
                Button(String(localized: "settings.openSettings")) {
                    onOpenSettings()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(CyclePhase.follicular.accentColor)
                .padding(.top, 2)
            }
        }
        .padding(18)
        .glassStyle(cornerRadius: 22)
    }

    private var statusColor: Color {
        switch authorizationState {
        case .authorized: CyclePhase.follicular.accentColor
        case .unknown: .orange
        case .denied: .red
        case .unavailable: .secondary
        }
    }

    private var statusTitle: String {
        switch authorizationState {
        case .unknown: String(localized: "onboarding.health.statusUnknownTitle")
        case .authorized: String(localized: "onboarding.health.statusAuthorizedTitle")
        case .denied: String(localized: "onboarding.health.statusLimitedTitle", defaultValue: "Nicht vollständig verbunden")
        case .unavailable: String(localized: "onboarding.health.statusUnavailableTitle")
        }
    }

    private var statusBody: String {
        switch authorizationState {
        case .unknown: String(localized: "onboarding.health.statusUnknownBody")
        case .authorized: String(localized: "onboarding.health.statusAuthorizedBody")
        case .denied: String(localized: "onboarding.health.statusLimitedBody", defaultValue: "CycleFlow darf aktuell nicht in Apple Health schreiben. Du kannst die Berechtigungen in den iPhone-Einstellungen anpassen.")
        case .unavailable: String(localized: "onboarding.health.statusUnavailableBody")
        }
    }
}

// MARK: - Preview Step

private struct PreviewOnboardingStep: View {
    let snapshot: OnboardingViewModel.PreviewSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepHeader(
                title: String(localized: "onboarding.preview.title", defaultValue: "Dein Quick Win für heute"),
                body: String(localized: "onboarding.preview.body", defaultValue: "Bevor du fertig bist, siehst du schon den Kernnutzen von CycleFlow: deinen Tagesfokus.")
            )

            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top, spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(snapshot.phase.accentColor.opacity(0.2))
                            .frame(width: 68, height: 68)
                            .blur(radius: 10)
                        Circle()
                            .fill(snapshot.phase.accentColor.opacity(0.15))
                            .frame(width: 68, height: 68)
                        Image(systemName: snapshot.phase.symbolName)
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(snapshot.phase.accentColor)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(snapshot.phase.localizedName) — \(snapshot.focus.title)")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(snapshot.focus.summary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Divider()

                HStack(spacing: 16) {
                    Label(snapshot.cycleDayLabel, systemImage: "calendar")
                        .font(.footnote.weight(.semibold))
                    Spacer()
                    Label(snapshot.phase.trainingFocus, systemImage: "figure.strengthtraining.traditional")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(20)
            .glassStyle(cornerRadius: 26)

            Text(
                String(
                    localized: "onboarding.preview.hint",
                    defaultValue: "Nach dem letzten Schritt landest du direkt beim ersten Eintrag."
                )
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Celebration Step

private struct CelebrationOnboardingStep: View {
    let snapshot: OnboardingViewModel.PreviewSnapshot

    @State private var checkmarkVisible = false
    @State private var glowVisible = false
    @State private var particlesVisible = false
    @State private var animateTrigger = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            stepHeader(
                title: String(localized: "onboarding.celebration.title", defaultValue: "Bereit."),
                body: String(localized: "onboarding.celebration.body", defaultValue: "Dein Today-Tab ist eingerichtet.")
            )

            heroCard
            footerText
        }
        .task {
            try? await Task.sleep(for: .milliseconds(100))
            animateTrigger = 1
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                checkmarkVisible = true
            }
            withAnimation(.easeOut(duration: 0.8).delay(0.15)) {
                glowVisible = true
                particlesVisible = true
            }
        }
    }

    private var heroCard: some View {
        VStack(spacing: 20) {
            ZStack {
                if glowVisible {
                    Circle()
                        .fill(snapshot.phase.accentColor.opacity(0.22))
                        .frame(width: 130, height: 130)
                        .blur(radius: 28)
                        .transition(.opacity)
                }

                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 72, weight: .bold))
                    .foregroundStyle(snapshot.phase.accentColor)
                    .keyframeAnimator(
                        initialValue: CheckmarkAnimValues(),
                        trigger: animateTrigger
                    ) { content, val in
                        content
                            .scaleEffect(val.scale)
                            .opacity(val.opacity)
                    } keyframes: { _ in
                        KeyframeTrack(\.scale) {
                            CubicKeyframe(0.4, duration: 0.01)
                            SpringKeyframe(1.15, duration: 0.28)
                            SpringKeyframe(0.95, duration: 0.12)
                            SpringKeyframe(1.0, duration: 0.1)
                        }
                        KeyframeTrack(\.opacity) {
                            CubicKeyframe(0.0, duration: 0.01)
                            CubicKeyframe(1.0, duration: 0.18)
                        }
                    }
            }
            .frame(height: 130)

            VStack(spacing: 6) {
                Text("\(snapshot.phase.localizedName) • \(snapshot.focus.title)")
                    .font(.title3.weight(.bold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text(
                    String(
                        localized: "onboarding.celebration.detail",
                        defaultValue: "Dein erster Eintrag macht die App sofort persönlicher."
                    )
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(28)
        .glassStyle(cornerRadius: 28)
    }

    private var footerText: some View {
        Text(
            String(
                localized: "onboarding.celebration.footer",
                defaultValue: "Import aus Apple Health oder Clue kannst du jederzeit in den Einstellungen nachholen."
            )
        )
        .font(.footnote)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 4)
    }
}

private struct CheckmarkAnimValues {
    var scale: CGFloat = 1.0
    var opacity: Double = 1.0
}

// MARK: - Training Goal Step

private struct TrainingGoalOnboardingStep: View {
    @Binding var selectedGoal: TrainingGoal

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text(String(localized: "onboarding.trainingGoal.title", defaultValue: "Was ist dein Trainingsfokus?"))
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)

                Text(String(localized: "onboarding.trainingGoal.subtitle", defaultValue: "CycleFlow passt deine Workout-Vorschläge an. Du kannst das jederzeit ändern."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 10) {
                ForEach(TrainingGoal.allCases) { goal in
                    GoalCard(goal: goal, isSelected: selectedGoal == goal) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                            selectedGoal = goal
                        }
                    }
                }
            }
        }
    }
}

private struct GoalCard: View {
    let goal: TrainingGoal
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 14) {
                Image(systemName: goal.icon)
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle().fill(isSelected ? Color.accentColor.opacity(0.15) : Color.primary.opacity(0.07))
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(goal.localizedName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(goal.localizedDescription)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary.opacity(0.35))
            }
            .padding(16)
            .glassStyle(cornerRadius: 20)
            .overlay {
                if isSelected {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color.accentColor.opacity(0.4), lineWidth: 1.5)
                }
            }
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isSelected)
        .animation(.spring(response: 0.25, dampingFraction: 0.75), value: isSelected)
    }
}

// MARK: - Shared Helpers

private struct OnboardingChoiceButton: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let isSelected: Bool
    let tint: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: systemImage)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(isSelected ? tint : .secondary)
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isSelected ? tint : .primary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 88, alignment: .topLeading)
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(isSelected ? tint.opacity(0.13) : Color.primary.opacity(0.05))
            )
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(isSelected ? tint.opacity(0.5) : Color.clear, lineWidth: 1.5)
            }
        }
        .buttonStyle(.plain)
        .animation(.spring(response: 0.25, dampingFraction: 0.75), value: isSelected)
        .sensoryFeedback(.selection, trigger: isSelected)
    }
}

private func stepHeader(title: String, body: String) -> some View {
    VStack(alignment: .leading, spacing: 8) {
        Text(title)
            .font(.system(size: 34, weight: .bold, design: .rounded))
            .fixedSize(horizontal: false, vertical: true)
        Text(body)
            .font(.body.weight(.medium))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
