import SwiftData
import SwiftUI
import UIKit

struct OnboardingView: View {
    @Environment(\.modelContext) private var modelContext

    let appViewModel: AppViewModel
    let settings: CycleSettings
    let records: [CycleRecord]

    @State private var viewModel: OnboardingViewModel
    @State private var healthKitManager = HealthKitManager()
    @State private var isTransitioning = false

    @Environment(\.openURL) private var openURL
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(appViewModel: AppViewModel, settings: CycleSettings, records: [CycleRecord]) {
        self.appViewModel = appViewModel
        self.settings = settings
        self.records = records
        _viewModel = State(initialValue: OnboardingViewModel(settings: settings))
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ZStack {
                AnimatedPhaseBackground(phase: currentPhase)

                VStack(spacing: 0) {
                    dotProgressIndicator
                        .padding(.top, 20)
                        .padding(.bottom, 8)

                    ScrollView {
                        currentStepView
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.horizontal, 24)
                            .padding(.top, 12)
                            .padding(.bottom, 120)
                    }
                    .scrollIndicators(.hidden)
                }

                VStack {
                    Spacer()
                    bottomActions
                        .padding(.horizontal, 24)
                        .padding(.bottom, 32)
                }
            }
            .ignoresSafeArea(edges: .bottom)
            .navigationBarBackButtonHidden(true)
            .overlay {
                if isTransitioning {
                    MagicTransitionOverlay(
                        snapshot: viewModel.previewSnapshot,
                        reduceMotion: reduceMotion
                    )
                    .transition(reduceMotion ? .identity : .opacity)
                }
            }
            .animation(reduceMotion ? .none : AppDesign.Motion.smooth, value: isTransitioning)
        }
        .task {
            healthKitManager.refreshAuthorizationState()
            if healthKitManager.authorizationState == .authorized {
                viewModel.wantsHealthSync = true
            }
        }
    }

    // MARK: - Phase

    private var currentPhase: CyclePhase {
        viewModel.currentStep.phase
    }

    // MARK: - Dot Progress

    private var dotProgressIndicator: some View {
        HStack(spacing: 7) {
            ForEach(OnboardingViewModel.Step.allCases) { step in
                let isCurrent = step == viewModel.currentStep
                let isPast = step.rawValue < viewModel.currentStep.rawValue

                Circle()
                    .fill(
                        (isCurrent || isPast)
                        ? AnyShapeStyle(currentPhase.accentColor)
                        : AnyShapeStyle(.white.opacity(0.25))
                    )
                    .frame(width: isCurrent ? 9 : 6, height: isCurrent ? 9 : 6)
                    .animation(reduceMotion ? .none : .spring(response: 0.3, dampingFraction: 0.7), value: viewModel.currentStep)
            }
        }
        .accessibilityLabel(String(
            format: String(localized: "onboarding.progress.accessibility.value", defaultValue: "Schritt %@ von %@"),
            "\(viewModel.currentStep.rawValue + 1)",
            "\(OnboardingViewModel.Step.allCases.count)"
        ))
    }

    // MARK: - Step Views

    @ViewBuilder
    private var currentStepView: some View {
        switch viewModel.currentStep {
        case .welcome:
            WelcomeOnboardingStep()

        case .cycleLength:
            CycleLengthOnboardingStep(
                cycleLength: viewModel.cycleLength,
                range: viewModel.cycleLengthRange,
                onReset: viewModel.resetCycleLength,
                onChange: viewModel.updateCycleLength(_:)
            )

        case .periodDuration:
            PeriodDurationOnboardingStep(
                periodDuration: viewModel.periodDuration,
                range: viewModel.periodDurationRange,
                onChange: viewModel.updatePeriodDuration(_:)
            )

        case .lastStart:
            LastStartOnboardingStep(
                lastPeriodStartDate: $viewModel.lastPeriodStartDate,
                accentColor: currentPhase.accentColor
            )

        case .health:
            HealthOnboardingStep(
                authorizationState: healthKitManager.authorizationState,
                isSyncEnabled: viewModel.wantsHealthSync,
                onConnect: requestHealthAuthorization,
                onOpenSettings: openAppSettings
            )

        case .trainingGoal:
            TrainingGoalOnboardingStep(
                selectedGoal: $viewModel.selectedTrainingGoal,
                accentColor: currentPhase.accentColor
            )
        }
    }

    // MARK: - Bottom Actions

    private var bottomActions: some View {
        VStack(spacing: 10) {
            let isHealthScreen = viewModel.currentStep == .health
            let isHealthUnknown = isHealthScreen && healthKitManager.authorizationState == .unknown

            // Primary button (hide if we are on Health screen and haven't connected yet)
            if !isHealthUnknown {
                Button(action: primaryAction) {
                    Text(viewModel.continueTitle)
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 17)
                        .background(currentPhase.accentColor, in: RoundedRectangle(cornerRadius: AppDesign.Radius.button, style: .continuous))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }

            // Secondary: back or skip
            if isHealthUnknown {
                Button(action: {
                    viewModel.wantsHealthSync = false
                    primaryAction()
                }) {
                    Text(String(localized: "onboarding.skip.now", defaultValue: "Nicht jetzt"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.plain)
            } else if viewModel.currentStep == .trainingGoal {
                Button(action: completeOnboarding) {
                    Text(String(localized: "onboarding.skip", defaultValue: "Überspringen"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.plain)
            } else if !viewModel.isFirstStep {
                Button(action: viewModel.goToPreviousStep) {
                    Text(String(localized: "onboarding.back", defaultValue: "Zurück"))
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Actions

    private func primaryAction() {
        if viewModel.isLastStep {
            startMagicTransition()
        } else {
            withAnimation(reduceMotion ? .none : AppDesign.Motion.smooth) {
                viewModel.goToNextStep()
            }
        }
    }

    private func startMagicTransition() {
        if reduceMotion {
            completeOnboarding()
            return
        }
        withAnimation(.easeIn(duration: 0.35)) {
            isTransitioning = true
        }
        Task {
            try? await Task.sleep(for: .milliseconds(1600))
            completeOnboarding()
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

// MARK: - Magic Transition Overlay

private struct MagicTransitionOverlay: View {
    let snapshot: OnboardingViewModel.PreviewSnapshot
    let reduceMotion: Bool

    @State private var appeared = false

    var body: some View {
        ZStack {
            snapshot.phase.surfaceGradient
                .ignoresSafeArea()

            VStack(spacing: 20) {
                Image(systemName: snapshot.phase.symbolName)
                    .font(.system(size: 52, weight: .bold))
                    .foregroundStyle(.white)
                    .opacity(appeared ? 1 : 0)
                    .scaleEffect(appeared ? 1 : 0.7)

                VStack(spacing: 8) {
                    Text("\(snapshot.phase.localizedName) · \(snapshot.cycleDayLabel)")
                        .font(.headline)
                        .foregroundStyle(.white.opacity(0.85))

                    Text(snapshot.focusTitle)
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 12)

                Text(String(localized: "onboarding.transition.message", defaultValue: "Dein Flow ist bereit."))
                    .font(.title3.weight(.medium))
                    .foregroundStyle(.white.opacity(0.75))
                    .opacity(appeared ? 1 : 0)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 32)
        }
        .onAppear {
            guard !reduceMotion else {
                appeared = true
                return
            }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.75).delay(0.1)) {
                appeared = true
            }
        }
    }
}

// MARK: - Screen 1: Welcome

private struct WelcomeOnboardingStep: View {
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .center, spacing: 16) {
            Text(String(localized: "onboarding.welcome.headline", defaultValue: "Dein Zyklus.\nDein Rhythmus."))
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : (reduceMotion ? 0 : 20))

            Text(String(localized: "onboarding.welcome.body", defaultValue: "Dein Training. Abgestimmt auf deinen Körper."))
                .font(.title3.weight(.medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : (reduceMotion ? 0 : 12))
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 32)
        .task {
            guard !reduceMotion else { appeared = true; return }
            withAnimation(.spring(response: 0.65, dampingFraction: 0.8)) {
                appeared = true
            }
        }
    }
}

// MARK: - Screen 2: Cycle Length

private struct CycleLengthOnboardingStep: View {
    let cycleLength: Int
    let range: ClosedRange<Int>
    let onReset: () -> Void
    let onChange: (Int) -> Void

    @State private var selection: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(cycleLength: Int, range: ClosedRange<Int>, onReset: @escaping () -> Void, onChange: @escaping (Int) -> Void) {
        self.cycleLength = cycleLength
        self.range = range
        self.onReset = onReset
        self.onChange = onChange
        _selection = State(initialValue: cycleLength)
    }

    var body: some View {
        VStack(alignment: .center, spacing: 32) {
            stepTitle(
                String(localized: "onboarding.cycleLength.title", defaultValue: "Wie lang ist\ndein Zyklus?")
            )

            VStack(spacing: 4) {
                Picker(
                    String(localized: "onboarding.setup.cycleLength"),
                    selection: $selection
                ) {
                    ForEach(range, id: \.self) { day in
                        Text("\(day)")
                            .font(.system(size: 28, weight: .semibold, design: .rounded))
                            .tag(day)
                    }
                }
                .pickerStyle(.wheel)
                .frame(height: 160)
                .onChange(of: selection) { _, newValue in
                    onChange(newValue)
                    AppDesign.Haptics.selection()
                }

                Text(String(localized: "calendar.days", defaultValue: "Tage"))
                    .font(.callout.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            Button(action: {
                withAnimation(reduceMotion ? .none : AppDesign.Motion.snappy) {
                    selection = 28
                    onReset()
                }
            }) {
                Text(String(localized: "onboarding.cycleLength.unsure", defaultValue: "Ich bin mir nicht sicher"))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 16)
        .onChange(of: cycleLength) { _, newValue in
            if newValue != selection { selection = newValue }
        }
    }
}

// MARK: - Screen 3: Period Duration

private struct PeriodDurationOnboardingStep: View {
    let periodDuration: Int
    let range: ClosedRange<Int>
    let onChange: (Int) -> Void

    @State private var selection: Int

    init(periodDuration: Int, range: ClosedRange<Int>, onChange: @escaping (Int) -> Void) {
        self.periodDuration = periodDuration
        self.range = range
        self.onChange = onChange
        _selection = State(initialValue: periodDuration)
    }

    var body: some View {
        VStack(alignment: .center, spacing: 32) {
            stepTitle(
                String(localized: "onboarding.periodDuration.title", defaultValue: "Wie lange dauert\ndeine Periode?")
            )

            VStack(spacing: 4) {
                Picker(
                    String(localized: "onboarding.setup.periodDuration"),
                    selection: $selection
                ) {
                    ForEach(range, id: \.self) { day in
                        Text("\(day)")
                            .font(.system(size: 28, weight: .semibold, design: .rounded))
                            .tag(day)
                    }
                }
                .pickerStyle(.wheel)
                .frame(height: 160)
                .onChange(of: selection) { _, newValue in
                    onChange(newValue)
                    AppDesign.Haptics.selection()
                }

                Text(String(localized: "calendar.days", defaultValue: "Tage"))
                    .font(.callout.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            Text(String(localized: "onboarding.periodDuration.hint", defaultValue: "Ungefähr ist gut genug."))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 16)
        .onChange(of: periodDuration) { _, newValue in
            if newValue != selection { selection = newValue }
        }
    }
}

// MARK: - Screen 4: Last Period Start

private struct LastStartOnboardingStep: View {
    @Binding var lastPeriodStartDate: Date
    let accentColor: Color

    var body: some View {
        VStack(alignment: .center, spacing: 24) {
            stepTitle(
                String(localized: "onboarding.lastStart.title", defaultValue: "Wann hat deine letzte\nPeriode begonnen?")
            )

            DatePicker(
                String(localized: "onboarding.lastStart.label"),
                selection: $lastPeriodStartDate,
                in: ...Date(),
                displayedComponents: .date
            )
            .datePickerStyle(.graphical)
            .tint(accentColor)
            .environment(\.layoutDirection, .leftToRight) // Optional ensure correct layout

            Text(String(localized: "onboarding.lastStart.hint", defaultValue: "Ungefähr ist gut genug."))
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 16)
    }
}

// MARK: - Screen 5: Health

private struct HealthOnboardingStep: View {
    let authorizationState: HealthKitManager.AuthorizationState
    let isSyncEnabled: Bool
    let onConnect: () -> Void
    let onOpenSettings: () -> Void

    var body: some View {
        VStack(alignment: .center, spacing: 32) {
            stepTitle(
                String(localized: "onboarding.health.headline", defaultValue: "Deine Daten,\ndeine Kontrolle.")
            )

            VStack(spacing: 24) {
                // Large Health symbol
                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(CyclePhase.follicular.accentColor)
                    .frame(maxWidth: .infinity)

                // CTA
                connectButton
                    .padding(.top, 8)

                // Privacy note
                Text(String(localized: "onboarding.health.privacyNote", defaultValue: "Daten bleiben sicher auf deinem iPhone."))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 16)
    }

    @ViewBuilder
    private var connectButton: some View {
        switch authorizationState {
        case .unknown:
            Button(action: onConnect) {
                Text(String(localized: "onboarding.health.connect", defaultValue: "Apple Health verbinden"))
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(CyclePhase.follicular.accentColor, in: RoundedRectangle(cornerRadius: AppDesign.Radius.button, style: .continuous))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity)

        case .authorized:
            VStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(CyclePhase.follicular.accentColor)
                Text(String(localized: "onboarding.health.connected", defaultValue: "Verbunden"))
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(CyclePhase.follicular.accentColor)
            }
            .frame(maxWidth: .infinity)

        case .denied:
            Button(action: onOpenSettings) {
                Text(String(localized: "settings.openSettings", defaultValue: "Einstellungen öffnen"))
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: AppDesign.Radius.button, style: .continuous))
                    .foregroundStyle(.primary)
            }
            .buttonStyle(.plain)

        case .unavailable:
            Text(String(localized: "onboarding.health.statusUnavailableTitle", defaultValue: "Health auf diesem Gerät nicht verfügbar"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Screen 6: Training Goal

private struct TrainingGoalOnboardingStep: View {
    @Binding var selectedGoal: TrainingGoal
    let accentColor: Color

    var body: some View {
        VStack(alignment: .center, spacing: 24) {
            VStack(alignment: .center, spacing: 6) {
                stepTitle(
                    String(localized: "onboarding.trainingGoal.title", defaultValue: "Was ist dein\nTrainingsfokus?")
                )

                Text(String(localized: "onboarding.trainingGoal.changeable", defaultValue: "Jederzeit änderbar."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 16)

            VStack(spacing: 12) {
                ForEach(TrainingGoal.allCases) { goal in
                    GoalTile(
                        goal: goal,
                        isSelected: selectedGoal == goal,
                        accentColor: accentColor,
                        onTap: { selectedGoal = goal }
                    )
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private struct GoalTile: View {
    let goal: TrainingGoal
    let isSelected: Bool
    let accentColor: Color
    let onTap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: {
            onTap()
            AppDesign.Haptics.selection()
        }) {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(isSelected ? accentColor.opacity(0.18) : Color.white.opacity(0.08))
                        .frame(width: 50, height: 50)
                    Image(systemName: goal.icon)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(isSelected ? accentColor : .secondary)
                }

                Text(goal.localizedName)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(isSelected ? accentColor : Color.secondary.opacity(0.35))
            }
            .padding(18)
            .background {
                RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                    .fill(isSelected ? accentColor.opacity(0.1) : Color.white.opacity(0.06))
                    .overlay {
                        RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                            .strokeBorder(
                                isSelected ? accentColor.opacity(0.6) : Color.white.opacity(0.12),
                                lineWidth: isSelected ? 1.5 : 1
                            )
                    }
            }
        }
        .buttonStyle(.plain)
        .animation(reduceMotion ? .none : .spring(response: 0.3, dampingFraction: 0.7), value: isSelected)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

// MARK: - Shared Helpers

private func stepTitle(_ text: String) -> some View {
    Text(text)
        .font(.system(size: 34, weight: .bold, design: .rounded))
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
}
