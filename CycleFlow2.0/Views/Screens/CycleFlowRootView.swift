import SwiftUI
import SwiftData
import UIKit

struct CycleFlowRootView: View {
    @Environment(\.modelContext) private var modelContext

    let appViewModel: AppViewModel
    let settings: CycleSettings
    let records: [CycleRecord]
    let entries: [CycleEntry]

    @Query(sort: \WorkoutEntry.date, order: .reverse) private var workouts: [WorkoutEntry]
    @Query(sort: \BodyMetric.date, order: .reverse) private var metrics: [BodyMetric]

    @State private var healthKitManager = HealthKitManager()
    @State private var todayViewModel = TodayViewModel()
    @State private var calendarResetToken = 0
    @State private var currentPhase: CyclePhase = .follicular
    @State private var showingSettings = false
    @State private var lastNonAddTab: AppViewModel.Tab = .today
    @State private var showingQuickAddSheet = false
    @State private var showingWorkoutLogFromRoot = false
    @State private var showingCheckinFromRoot = false
    @State private var showingWeightLogFromRoot = false
    #if DEBUG
    @State private var showingPredictionDebug = false
    #endif

    /// Symptoms that appeared in any of the 3 most recent entries with symptoms — shown as hints in PeriodLogSheet
    private var suggestedSymptoms: Set<Symptom> {
        let recent = entries
            .filter { $0.symptoms.isEmpty == false }
            .sorted { $0.date > $1.date }
            .prefix(3)
        return Set(recent.flatMap(\.symptoms))
    }

    private func computeCurrentPhase() -> CyclePhase {
        let calculator = CycleCalculator()
        let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
        let currentDay = calculator.cycleDay(from: settings.lastPeriodStartDate, cycleLength: cycleLength)
        return calculator.phase(cycleDay: currentDay, periodDuration: periodDuration, cycleLength: cycleLength)
    }

    var body: some View {
        @Bindable var viewModel = appViewModel

        ZStack {
            AnimatedPhaseBackground(phase: currentPhase)

            TabView(selection: $viewModel.selectedTab) {
                TodayScreen(
                    settings: settings,
                    records: records,
                    entries: entries,
                    healthKitManager: healthKitManager,
                    onShowSettings: {
                        showingSettings = true
                    }
                )
                .tag(AppViewModel.Tab.today)
                .tabItem {
                    Label(AppViewModel.Tab.today.title, systemImage: AppViewModel.Tab.today.symbolName)
                }

                CalendarScreen(
                    settings: settings,
                    records: records,
                    entries: entries,
                    healthKitManager: healthKitManager,
                    resetToTodayToken: calendarResetToken
                )
                    .tag(AppViewModel.Tab.calendar)
                    .tabItem {
                        Label(AppViewModel.Tab.calendar.title, systemImage: AppViewModel.Tab.calendar.symbolName)
                    }

                Color.clear
                    .tag(AppViewModel.Tab.add)
                    .tabItem {
                        Label(AppViewModel.Tab.add.title, systemImage: AppViewModel.Tab.add.symbolName)
                    }

                InsightsScreen(settings: settings, records: records)
                    .tag(AppViewModel.Tab.insights)
                    .tabItem {
                        Label(AppViewModel.Tab.insights.title, systemImage: AppViewModel.Tab.insights.symbolName)
                    }

                KnowledgePlaceholderView()
                    .tag(AppViewModel.Tab.knowledge)
                    .tabItem {
                        Label(AppViewModel.Tab.knowledge.title, systemImage: AppViewModel.Tab.knowledge.symbolName)
                    }
            }
            .tint(currentPhase.accentColor)
            .scrollContentBackground(.hidden)
            .background(Color.clear)
            .background(
                TabRetapObserver { tab in
                    if tab == .calendar {
                        calendarResetToken += 1
                    }
                }
            )

            #if DEBUG
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    PredictionDebugLauncherButton {
                        PredictionDebug.counter("CycleFlowRootView.debugPanel.open")
                        showingPredictionDebug = true
                    }
                }
            }
            #endif
        }
        .sheet(isPresented: $viewModel.isPresentingPeriodSheet) {
            PeriodLogSheet(suggestedSymptoms: suggestedSymptoms) {
                todayViewModel.makeDraft(from: entries)
            } onSave: { draft in
                try await todayViewModel.save(
                    draft: draft,
                    modelContext: modelContext,
                    settings: settings,
                    records: records,
                    healthKitManager: healthKitManager
                )
                AnalyticsService.shared.trackFirstPeriodLogged()
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsScreen(
                settings: settings,
                entries: entries,
                healthKitManager: healthKitManager
            )
        }
        .sheet(item: $healthKitManager.pendingWorkoutEnrichment) { pending in
            WorkoutCompletionSheet(
                pending: pending,
                existingWorkouts: workouts,
                settings: settings,
                records: records
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showingWorkoutLogFromRoot) {
            WorkoutLogSheet(settings: settings, records: records, workouts: workouts)
        }
        .sheet(isPresented: $showingWeightLogFromRoot) {
            BodyWeightLogSheet(settings: settings, records: records)
        }
        .sheet(isPresented: $showingCheckinFromRoot) {
            MorningCheckinSheet(
                phase: currentPhase,
                onSave: { _ in
                    todayViewModel.applyCheckin(workouts: workouts, metrics: metrics, records: records)
                },
                onSkip: {
                    // no-op
                }
            )
        }
        #if DEBUG
        .sheet(isPresented: $showingPredictionDebug) {
            PredictionDebugPanelView()
        }
        #endif
        .sheet(isPresented: $showingQuickAddSheet) {
            QuickAddSheet(
                phaseColor: currentPhase.accentColor,
                onSelectPeriod: {
                    viewModel.isPresentingPeriodSheet = true
                },
                onSelectCheckin: {
                    showingCheckinFromRoot = true
                },
                onSelectWorkout: {
                    showingWorkoutLogFromRoot = true
                },
                onSelectWeight: {
                    showingWeightLogFromRoot = true
                }
            )
            .presentationDetents([.height(320)])
            .presentationDragIndicator(.visible)
        }
        .task(id: settings.healthKitSyncEnabled) {
            PredictionDebug.counter("CycleFlowRootView.healthKit.task")
            PredictionDebug.event(
                "root.healthkit.task.triggered",
                metadata: [
                    "enabled": settings.healthKitSyncEnabled ? "1" : "0",
                ],
                logger: PredictionLog.lifecycle
            )

            guard settings.healthKitSyncEnabled else {
                return
            }

            await PredictionDebug.measure("CycleFlowRootView.requestHealthAuthorization") {
                await healthKitManager.requestAuthorizationIfNeeded()
            }
            let existingDailyHealthContexts = (try? modelContext.fetch(FetchDescriptor<DailyHealthContext>())) ?? []
            _ = await healthKitManager.importDailyHealthContexts(
                modelContext: modelContext,
                settings: settings,
                records: records,
                existingContexts: existingDailyHealthContexts
            )
            healthKitManager.startBackgroundObservers()
            PredictionDebug.event(
                "root.healthkit.task.completed",
                metadata: [
                    "enabled": settings.healthKitSyncEnabled ? "1" : "0",
                    "contexts": "\(existingDailyHealthContexts.count)",
                ],
                logger: PredictionLog.lifecycle,
                level: .info
            )
        }
        .onChange(of: NotificationManager.shared.pendingDeepLinkTarget) { _, target in
            guard let target else { return }
            switch target {
            case .today:
                viewModel.selectedTab = .today
            case .periodLog:
                viewModel.selectedTab = .today
                viewModel.isPresentingPeriodSheet = true
            }
            NotificationManager.shared.pendingDeepLinkTarget = nil
        }
        .onChange(of: viewModel.selectedTab) { oldValue, newValue in
            PredictionDebug.event(
                "root.tab.changed",
                metadata: [
                    "from": "\(oldValue)",
                    "to": "\(newValue)",
                ],
                logger: PredictionLog.lifecycle,
                level: .info
            )
            if newValue == .add {
                // Revert to the last non-add tab and show the quick add sheet from the bottom.
                viewModel.selectedTab = lastNonAddTab
                showingQuickAddSheet = true
            } else {
                lastNonAddTab = newValue
            }
        }
        .onAppear {
            PredictionDebug.counter("CycleFlowRootView.appear")
            currentPhase = computeCurrentPhase()
        }
        .onChange(of: settings.lastPeriodStartDate) { _, _ in
            currentPhase = computeCurrentPhase()
        }
        .onChange(of: records.count) { _, _ in
            currentPhase = computeCurrentPhase()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            Task { await PurchaseManager.shared.updateEntitlements() }
        }
        .predictionDebugRenderProbe("CycleFlowRootView")
    }
}

private struct QuickAddSheet: View {
    @Environment(\.dismiss) private var dismiss

    let phaseColor: Color
    let onSelectPeriod: () -> Void
    let onSelectCheckin: () -> Void
    let onSelectWorkout: () -> Void
    let onSelectWeight: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                VStack(spacing: 8) {
                    Text(String(localized: "quickAdd.title", defaultValue: "Was möchtest du tracken?"))
                        .font(.title2.weight(.bold))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)

                    Text(String(localized: "quickAdd.subtitle", defaultValue: "Wähle einen Eintrag aus"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                }
                .padding(.bottom, 4)

                GlassEffectContainer(spacing: 16) {
                    VStack(spacing: 14) {
                        quickAddButton(
                            title: String(localized: "quickAdd.period", defaultValue: "Periode tracken"),
                            systemImage: "drop.fill",
                            action: onSelectPeriod
                        )
                        quickAddButton(
                            title: String(localized: "quickAdd.checkin", defaultValue: "Check-In tracken"),
                            systemImage: "sun.horizon.fill",
                            action: onSelectCheckin
                        )
                        quickAddButton(
                            title: String(localized: "quickAdd.workout", defaultValue: "Workout tracken"),
                            systemImage: "dumbbell.fill",
                            action: onSelectWorkout
                        )
                        quickAddButton(
                            title: String(localized: "quickAdd.weight", defaultValue: "Gewicht tracken"),
                            systemImage: "scalemass.fill",
                            action: onSelectWeight
                        )
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .presentationBackground(.clear)
        }
    }

    private func quickAddButton(title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button {
            dismiss()

            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(150))
                action()
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .frame(width: 24)
                    .foregroundStyle(phaseColor)

                Text(title)
                    .font(.headline)

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .modifier(QuickAddButtonSurface())
        }
        .buttonStyle(.plain)
    }
}

private struct QuickAddButtonSurface: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content
                .glassEffect(
                    .regular.tint(.white.opacity(0.08)).interactive(),
                    in: .rect(cornerRadius: 20)
                )
        } else {
            content
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                )
        }
    }
}

private struct KnowledgePlaceholderView: View {
    var body: some View {
        NavigationStack {
            Text(String(localized: "tab.knowledge", defaultValue: "Wissen"))
                .font(.title.weight(.bold))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(AppDesign.Palette.screenBackground)
                .navigationTitle(String(localized: "tab.knowledge", defaultValue: "Wissen"))
                .navigationBarTitleDisplayMode(.large)
        }
    }
}

private struct TabRetapObserver: UIViewControllerRepresentable {
    let onRetap: (AppViewModel.Tab) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onRetap: onRetap)
    }

    func makeUIViewController(context: Context) -> ObserverViewController {
        let controller = ObserverViewController()
        controller.coordinator = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: ObserverViewController, context: Context) {
        context.coordinator.onRetap = onRetap
        context.coordinator.installIfNeeded(from: uiViewController)
    }

    final class Coordinator: NSObject {
        private weak var tabBarController: UITabBarController?
        private weak var tabBar: UITabBar?
        private weak var tapRecognizer: UITapGestureRecognizer?
        var onRetap: (AppViewModel.Tab) -> Void

        init(onRetap: @escaping (AppViewModel.Tab) -> Void) {
            self.onRetap = onRetap
        }

        func installIfNeeded(from viewController: UIViewController) {
            guard let tabBarController = viewController.tabBarController else {
                // tabBarController noch nicht verfügbar – kein async scheduling,
                // viewDidAppear übernimmt die Installation sobald die View im Hierarchy ist.
                return
            }

            install(on: tabBarController)
        }

        private func install(on tabBarController: UITabBarController) {
            if self.tabBarController !== tabBarController {
                removeGestureRecognizer()
                self.tabBarController = tabBarController
            }

            if tabBar !== tabBarController.tabBar {
                removeGestureRecognizer()
                let recognizer = UITapGestureRecognizer(target: self, action: #selector(handleTabBarTap(_:)))
                recognizer.cancelsTouchesInView = false
                tabBarController.tabBar.addGestureRecognizer(recognizer)
                tabBar = tabBarController.tabBar
                tapRecognizer = recognizer
            }
        }

        @objc private func handleTabBarTap(_ recognizer: UITapGestureRecognizer) {
            guard let tabBarController,
                  let tabBar else {
                return
            }

            let location = recognizer.location(in: tabBar)
            let tabCount = CGFloat(AppViewModel.Tab.allCases.count)
            guard tabCount > 0 else {
                return
            }

            let rawIndex = Int((location.x / max(tabBar.bounds.width, 1)) * tabCount)
            let index = min(max(rawIndex, 0), AppViewModel.Tab.allCases.count - 1)

            if tabBarController.selectedIndex == index {
                onRetap(AppViewModel.Tab.allCases[index])
            }
        }

        private func removeGestureRecognizer() {
            if let tapRecognizer, let tabBar {
                tabBar.removeGestureRecognizer(tapRecognizer)
            }
            self.tabBar = nil
            self.tapRecognizer = nil
        }
    }

    final class ObserverViewController: UIViewController {
        weak var coordinator: Coordinator?

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            coordinator?.installIfNeeded(from: self)
        }

        override func viewDidLayoutSubviews() {
            super.viewDidLayoutSubviews()
            coordinator?.installIfNeeded(from: self)
        }
    }
}
