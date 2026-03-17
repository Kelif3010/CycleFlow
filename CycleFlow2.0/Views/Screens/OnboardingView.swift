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
            ZStack {
                AnimatedPhaseBackground(phase: viewModel.currentStep.phase)

                VStack(alignment: .leading, spacing: 22) {
                    progressHeader
                    currentStepView
                    bottomActions
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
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

    private var progressHeader: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(String(localized: "onboarding.title"))
                    .font(.system(size: 34, weight: .bold, design: .rounded))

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
        }
    }

    @ViewBuilder
    private var currentStepView: some View {
        switch viewModel.currentStep {
        case .welcome:
            WelcomeOnboardingStep()
        case .setup:
            SetupOnboardingStep(
                cycleLength: $viewModel.cycleLength,
                periodDuration: $viewModel.periodDuration
            )
        case .lastStart:
            LastStartOnboardingStep(lastPeriodStartDate: $viewModel.lastPeriodStartDate)
        case .import:
            ImportOnboardingStep()
        case .health:
            HealthOnboardingStep(
                authorizationState: healthKitManager.authorizationState,
                isSyncEnabled: viewModel.wantsHealthSync,
                onConnect: requestHealthAuthorization,
                onOpenSettings: openAppSettings
            )
        }
    }

    private var bottomActions: some View {
        VStack(spacing: 12) {
            Button(action: primaryAction) {
                Text(viewModel.continueTitle)
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(viewModel.currentStep.phase.accentColor, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .foregroundStyle(.white)
            }

            if viewModel.isFirstStep == false {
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
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .task {
            revealHighlights = true
        }
    }
}

private struct SetupOnboardingStep: View {
    @Binding var cycleLength: Double
    @Binding var periodDuration: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            stepHeader(
                title: String(localized: "onboarding.setup.title"),
                body: String(localized: "onboarding.setup.body")
            )

            OnboardingSliderCard(
                title: String(localized: "onboarding.setup.cycleLength"),
                valueText: "\(Int(cycleLength.rounded()))"
            ) {
                Slider(value: $cycleLength, in: 21...45, step: 1)
                    .tint(CyclePhase.ovulation.accentColor)
            }

            OnboardingSliderCard(
                title: String(localized: "onboarding.setup.periodDuration"),
                valueText: "\(Int(periodDuration.rounded()))"
            ) {
                Slider(value: $periodDuration, in: 1...14, step: 1)
                    .tint(CyclePhase.menstruation.accentColor)
            }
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

private struct ImportOnboardingStep: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            stepHeader(
                title: String(localized: "onboarding.import.title"),
                body: String(localized: "onboarding.import.body")
            )

            VStack(alignment: .leading, spacing: 14) {
                ImportOptionRow(
                    symbol: "square.and.arrow.down.on.square.fill",
                    title: String(localized: "onboarding.import.healthTitle"),
                    detail: String(localized: "onboarding.import.healthBody")
                )
                ImportOptionRow(
                    symbol: "tray.full.fill",
                    title: String(localized: "onboarding.import.clueFloTitle"),
                    detail: String(localized: "onboarding.import.clueFloBody")
                )
            }
            .padding(20)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))

            Text(String(localized: "onboarding.import.skipHint"))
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
            return String(localized: "onboarding.health.statusDeniedTitle")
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
            return String(localized: "onboarding.health.statusDeniedBody")
        case .unavailable:
            return String(localized: "onboarding.health.statusUnavailableBody")
        }
    }
}

private struct OnboardingSliderCard<Content: View>: View {
    let title: String
    let valueText: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(title)
                    .font(.headline)
                Spacer()
                Text(valueText)
                    .font(.title3.weight(.bold))
            }

            content
        }
        .padding(20)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

private struct ImportOptionRow: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: symbol)
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .foregroundStyle(.secondary)
            }
        }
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
        Text(body)
            .font(.title3.weight(.medium))
            .foregroundStyle(.secondary)
    }
}
