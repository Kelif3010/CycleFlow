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

                VStack(alignment: .leading, spacing: 22) {
                    progressHeader
                    ScrollView {
                        currentStepView
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.top, 4)
                            .padding(.bottom, scrollContentBottomInset)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                    .scrollIndicators(.hidden)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)

                bottomActions
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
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

    private var scrollContentBottomInset: CGFloat {
        viewModel.isFirstStep ? 128 : 196
    }

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(String(localized: "onboarding.title"))
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .fixedSize(horizontal: false, vertical: true)

                Spacer()

                Text(
                    String(
                        format: String(localized: "onboarding.progress"),
                        locale: .current,
                        viewModel.currentStep.rawValue + 1,
                        OnboardingViewModel.Step.allCases.count
                    )
                )
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.white.opacity(0.18))
                    Capsule()
                        .fill(viewModel.currentStep.phase.accentColor)
                        .frame(width: proxy.size.width * viewModel.progressValue)
                }
            }
            .frame(height: 8)
            .accessibilityLabel(String(localized: "onboarding.progress.accessibility.label", defaultValue: "Fortschritt"))
            .accessibilityValue(
                String(
                    format: String(localized: "onboarding.progress.accessibility.value", defaultValue: "Schritt %@ von %@"),
                    "\(viewModel.currentStep.rawValue + 1)",
                    "\(OnboardingViewModel.Step.allCases.count)"
                )
            )
        }
    }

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

    private var bottomActions: some View {
        VStack(spacing: 12) {
            Button(action: primaryAction) {
                Text(viewModel.continueTitle)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(backgroundPhase.accentColor, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .foregroundStyle(.white)
            }

            if viewModel.currentStep == .trainingGoal {
                Button(action: completeOnboarding) {
                    Text(String(localized: "onboarding.skip", defaultValue: "Überspringen"))
                        .fontWeight(.medium)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 17)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
            } else if viewModel.isFirstStep == false {
                Button(action: viewModel.goToPreviousStep) {
                    Text(String(localized: "onboarding.back"))
                        .fontWeight(.medium)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 17)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }
            }
        }
    }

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
        guard let url = URL(string: UIApplication.openSettingsURLString) else {
            return
        }

        openURL(url)
    }
}

// MARK: - Training Goal Onboarding Step

private struct TrainingGoalOnboardingStep: View {
    @Binding var selectedGoal: TrainingGoal

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text(String(localized: "onboarding.trainingGoal.title", defaultValue: "Was ist dein Trainingsfokus?"))
                    .font(.title2.weight(.bold))
                    .fixedSize(horizontal: false, vertical: true)

                Text(String(localized: "onboarding.trainingGoal.subtitle", defaultValue: "CycleFlow passt deine Workout-Vorschläge an. Du kannst das jederzeit in den Einstellungen ändern."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 12) {
                ForEach(TrainingGoal.allCases) { goal in
                    GoalCard(goal: goal, isSelected: selectedGoal == goal) {
                        selectedGoal = goal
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
                ZStack {
                    Circle()
                        .fill(isSelected ? Color.accentColor.opacity(0.16) : Color(uiColor: .tertiarySystemFill))
                        .frame(width: 44, height: 44)
                    Image(systemName: goal.icon)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
                }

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
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary.opacity(0.4))
            }
            .padding(14)
            .background(
                AppDesign.Palette.cardBackground,
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(
                        isSelected ? Color.accentColor.opacity(0.5) : Color.clear,
                        lineWidth: 1.5
                    )
            }
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
    }
}

private struct WelcomeOnboardingStep: View {
    @State private var revealHighlights = false

    private let highlights: [(icon: String, title: LocalizedStringKey)] = [
        ("sparkles", "onboarding.welcome.highlight1"),
        ("chart.line.uptrend.xyaxis", "onboarding.welcome.highlight2"),
        ("figure.strengthtraining.traditional", "onboarding.welcome.highlight3"),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "onboarding.welcome.title"))
                    .font(.system(size: 38, weight: .bold, design: .rounded))
                Text(String(localized: "onboarding.welcome.body"))
                    .font(.title3.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 14) {
                ForEach(Array(highlights.enumerated()), id: \.offset) { item in
                    HStack(spacing: 14) {
                        Image(systemName: item.element.icon)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 50, height: 50)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                        Text(item.element.title)
                            .font(.body.weight(.medium))
                            .foregroundStyle(.primary)

                        Spacer()
                    }
                    .padding(18)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .opacity(revealHighlights ? 1 : 0)
                    .offset(y: revealHighlights ? 0 : 16)
                    .animation(.spring(response: 0.55, dampingFraction: 0.82).delay(Double(item.offset) * 0.08), value: revealHighlights)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .task {
            revealHighlights = true
        }
    }
}

private struct SetupOnboardingStep: View {
    let knowsCycleLength: Bool
    let cycleLength: Int
    let periodDuration: Int
    let onKnowledgeChange: (Bool) -> Void
    let onCycleLengthChange: (Int) -> Void
    let onPeriodDurationChange: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            stepHeader(
                title: String(localized: "onboarding.setup.title"),
                body: String(localized: "onboarding.setup.body")
            )

            VStack(alignment: .leading, spacing: 14) {
                Text(
                    String(
                        localized: "onboarding.setup.knowsCycleLength",
                        defaultValue: "Weißt du deine Zykluslänge ungefähr?"
                    )
                )
                .font(.headline)

                Text(
                    String(
                        localized: "onboarding.setup.knowsCycleLength.body",
                        defaultValue: "Wenn nicht, starten wir sicher mit 28 Tagen. Du kannst das später jederzeit ändern."
                    )
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 12) {
                    OnboardingChoiceButton(
                        title: String(
                            localized: "onboarding.setup.knowsCycleLength.yes",
                            defaultValue: "Ja, ungefähr"
                        ),
                        subtitle: String(
                            localized: "onboarding.setup.knowsCycleLength.yesBody",
                            defaultValue: "Ich stelle den Wert jetzt ein."
                        ),
                        systemImage: "checkmark.circle.fill",
                        isSelected: knowsCycleLength,
                        tint: CyclePhase.ovulation.accentColor,
                        action: {
                            onKnowledgeChange(true)
                        }
                    )

                    OnboardingChoiceButton(
                        title: String(
                            localized: "onboarding.setup.knowsCycleLength.no",
                            defaultValue: "Nein"
                        ),
                        subtitle: String(
                            localized: "onboarding.setup.knowsCycleLength.noBody",
                            defaultValue: "Starte mit 28 Tagen."
                        ),
                        systemImage: "arrow.trianglehead.clockwise",
                        isSelected: knowsCycleLength == false,
                        tint: CyclePhase.follicular.accentColor,
                        action: {
                            onKnowledgeChange(false)
                        }
                    )
                }
            }
            .padding(20)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

            if knowsCycleLength {
                OnboardingStepperCard(
                    title: String(localized: "onboarding.setup.cycleLength"),
                    subtitle: String(
                        localized: "onboarding.setup.cycleLength.hint",
                        defaultValue: "Passe nur an, wenn du deine typische Länge ungefähr kennst."
                    ),
                    valueText: "\(cycleLength) \(String(localized: "calendar.days", defaultValue: "Tage"))",
                    tint: CyclePhase.ovulation.accentColor,
                    value: cycleLength,
                    range: 21...45,
                    onChange: onCycleLengthChange
                )
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    Label(
                        String(
                            localized: "onboarding.setup.defaultCycleLength.title",
                            defaultValue: "Kein Problem, wir starten mit 28 Tagen."
                        ),
                        systemImage: "sparkles"
                    )
                    .font(.headline)
                    .foregroundStyle(CyclePhase.follicular.accentColor)

                    Text(
                        String(
                            localized: "onboarding.setup.defaultCycleLength.body",
                            defaultValue: "Sobald du ein paar Einträge gesammelt hast, kannst du deinen Wert später in den Einstellungen anpassen."
                        )
                    )
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                    Text("\(cycleLength) \(String(localized: "calendar.days", defaultValue: "Tage"))")
                        .font(.title3.weight(.bold))
                        .contentTransition(.numericText())
                }
                .padding(20)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            }

            OnboardingStepperCard(
                title: String(localized: "onboarding.setup.periodDuration"),
                subtitle: String(
                    localized: "onboarding.setup.periodDuration.hint",
                    defaultValue: "Auch hier reicht eine ehrliche Näherung. Du kannst alles später ändern."
                ),
                valueText: "\(periodDuration) \(String(localized: "calendar.days", defaultValue: "Tage"))",
                tint: CyclePhase.menstruation.accentColor,
                value: periodDuration,
                range: 1...min(14, cycleLength),
                onChange: onPeriodDurationChange
            )
        }
    }
}

private struct LastStartOnboardingStep: View {
    @Binding var lastPeriodStartDate: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            stepHeader(
                title: String(localized: "onboarding.lastStart.title"),
                body: String(localized: "onboarding.lastStart.body")
            )

            VStack(alignment: .leading, spacing: 16) {
                DatePicker(
                    String(localized: "onboarding.lastStart.label"),
                    selection: $lastPeriodStartDate,
                    in: ...Date(),
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)
            }
            .padding(20)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
    }
}

private struct PreviewOnboardingStep: View {
    let snapshot: OnboardingViewModel.PreviewSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            stepHeader(
                title: String(
                    localized: "onboarding.preview.title",
                    defaultValue: "Dein Quick Win für heute"
                ),
                body: String(
                    localized: "onboarding.preview.body",
                    defaultValue: "Bevor du fertig bist, siehst du schon den Kernnutzen von CycleFlow: deinen Tagesfokus."
                )
            )

            VStack(alignment: .leading, spacing: 14) {
                Text(
                    String(
                        localized: "onboarding.preview.card.title",
                        defaultValue: "So sieht dein heutiger Fokus aus"
                    )
                )
                .font(.headline)

                HStack(alignment: .top, spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(snapshot.phase.accentColor.opacity(0.18))
                            .frame(width: 60, height: 60)

                        Image(systemName: snapshot.phase.symbolName)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(snapshot.phase.accentColor)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(snapshot.phase.localizedName) — \(snapshot.focus.title)")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.primary)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(snapshot.focus.summary)
                            .font(.body.weight(.medium))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Divider()

                Label(snapshot.cycleDayLabel, systemImage: "calendar")
                    .font(.subheadline.weight(.semibold))
                Label(snapshot.phase.trainingFocus, systemImage: "figure.strengthtraining.traditional")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(20)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

            Text(
                String(
                    localized: "onboarding.preview.hint",
                    defaultValue: "Nach dem letzten Schritt landest du direkt beim ersten Eintrag statt in einer leeren App."
                )
            )
            .font(.footnote.weight(.medium))
            .foregroundStyle(.secondary)
        }
    }
}

private struct CelebrationOnboardingStep: View {
    let snapshot: OnboardingViewModel.PreviewSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            stepHeader(
                title: String(
                    localized: "onboarding.celebration.title",
                    defaultValue: "Bereit."
                ),
                body: String(
                    localized: "onboarding.celebration.body",
                    defaultValue: "Dein Today-Tab ist eingerichtet. Der nächste Tap öffnet direkt deinen ersten Eintrag."
                )
            )

            VStack(spacing: 18) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 54, weight: .bold))
                    .foregroundStyle(snapshot.phase.accentColor)

                Text("\(snapshot.phase.localizedName) • \(snapshot.focus.title)")
                    .font(.title3.weight(.bold))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)

                Text(
                    String(
                        localized: "onboarding.celebration.detail",
                        defaultValue: "Dein erster Eintrag macht die App sofort persönlicher und bringt dich direkt in den echten Daily-Flow."
                    )
                )
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(24)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

            Text(
                String(
                    localized: "onboarding.celebration.footer",
                    defaultValue: "Import aus Apple Health oder Clue kannst du später jederzeit in den Einstellungen nachholen."
                )
            )
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
        }
    }
}

private struct HealthOnboardingStep: View {
    let authorizationState: HealthKitManager.AuthorizationState
    let isSyncEnabled: Bool
    let onConnect: () -> Void
    let onOpenSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            stepHeader(
                title: String(localized: "onboarding.health.title"),
                body: String(localized: "onboarding.health.body")
            )

            VStack(alignment: .leading, spacing: 14) {
                HealthDataTypeRow(
                    symbol: "drop.fill",
                    title: String(localized: "onboarding.health.typePeriodTitle"),
                    detail: String(localized: "onboarding.health.typePeriodBody")
                )
                HealthDataTypeRow(
                    symbol: "figure.run",
                    title: String(localized: "onboarding.health.typeWorkoutTitle"),
                    detail: String(localized: "onboarding.health.typeWorkoutBody")
                )
                HealthDataTypeRow(
                    symbol: "moon.zzz.fill",
                    title: String(localized: "onboarding.health.typeRecoveryTitle"),
                    detail: String(localized: "onboarding.health.typeRecoveryBody")
                )
            }
            .padding(20)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

            VStack(alignment: .leading, spacing: 12) {
                Text(statusTitle)
                    .font(.headline)
                Text(statusBody)
                    .foregroundStyle(.secondary)

                if authorizationState == .unknown {
                    Button(String(localized: "onboarding.health.connect")) {
                        onConnect()
                    }
                    .font(.subheadline.weight(.semibold))
                } else if authorizationState == .denied {
                    Button(String(localized: "settings.openSettings")) {
                        onOpenSettings()
                    }
                    .font(.subheadline.weight(.semibold))
                } else if isSyncEnabled {
                    Label(String(localized: "onboarding.health.connected"), systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CyclePhase.follicular.accentColor)
                }
            }
            .padding(20)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "settings.disclaimerTitle"))
                    .font(.headline)
                Text(String(localized: "settings.disclaimerBody"))
                    .foregroundStyle(.secondary)
            }
            .padding(20)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        }
    }

    private var statusTitle: String {
        switch authorizationState {
        case .unknown:
            return String(localized: "onboarding.health.statusUnknownTitle")
        case .authorized:
            return String(localized: "onboarding.health.statusAuthorizedTitle")
        case .denied:
            return String(
                localized: "onboarding.health.statusLimitedTitle",
                defaultValue: "Apple Health nicht vollständig verbunden"
            )
        case .unavailable:
            return String(localized: "onboarding.health.statusUnavailableTitle")
        }
    }

    private var statusBody: String {
        switch authorizationState {
        case .unknown:
            return String(localized: "onboarding.health.statusUnknownBody")
        case .authorized:
            return String(localized: "onboarding.health.statusAuthorizedBody")
        case .denied:
            return String(
                localized: "onboarding.health.statusLimitedBody",
                defaultValue: "CycleFlow darf aktuell nicht in Apple Health schreiben. Wenn du nur einzelne Bereiche erlaubt hast, ist das okay: Lesen und Import können je nach Auswahl trotzdem funktionieren. Für vollständigen Sync kannst du die Berechtigungen später in den iPhone-Einstellungen anpassen."
            )
        case .unavailable:
            return String(localized: "onboarding.health.statusUnavailableBody")
        }
    }
}

private struct OnboardingStepperCard: View {
    let title: String
    let subtitle: String
    let valueText: String
    let tint: Color
    let value: Int
    let range: ClosedRange<Int>
    let onChange: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(alignment: .firstTextBaseline) {
                Text(valueText)
                    .font(.title3.weight(.bold))
                    .contentTransition(.numericText())
                Spacer()
            }

            Stepper(
                value: Binding(
                    get: { value },
                    set: onChange
                ),
                in: range
            ) {
                Text(
                    String(
                        localized: "onboarding.stepper.adjust",
                        defaultValue: "Mit Plus oder Minus anpassen"
                    )
                )
                .font(.subheadline.weight(.semibold))
            }
            .tint(tint)
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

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
                HStack(spacing: 10) {
                    Image(systemName: systemImage)
                        .font(.headline.weight(.bold))
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, minHeight: 108, alignment: .topLeading)
            .padding(16)
            .background(backgroundStyle, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(borderColor, lineWidth: isSelected ? 2 : 1)
            )
            .foregroundStyle(foregroundStyle)
        }
        .buttonStyle(.plain)
    }

    private var backgroundStyle: AnyShapeStyle {
        if isSelected {
            return AnyShapeStyle(tint.opacity(0.18))
        }

        return AnyShapeStyle(.ultraThinMaterial)
    }

    private var borderColor: Color {
        isSelected ? tint : .white.opacity(0.16)
    }

    private var foregroundStyle: AnyShapeStyle {
        AnyShapeStyle(isSelected ? tint : Color.primary)
    }
}

private struct HealthDataTypeRow: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(CyclePhase.follicular.accentColor)
                .frame(width: 18)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private func stepHeader(title: String, body: String) -> some View {
    VStack(alignment: .leading, spacing: 10) {
        Text(title)
            .font(.system(size: 36, weight: .bold, design: .rounded))
            .fixedSize(horizontal: false, vertical: true)
        Text(body)
            .font(.title3.weight(.medium))
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
