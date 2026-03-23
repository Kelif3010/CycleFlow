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

    @State private var healthKitManager = HealthKitManager()
    @State private var todayViewModel = TodayViewModel()
    @State private var calendarResetToken = 0
    @State private var showingSettings = false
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

    private var currentPhase: CyclePhase {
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
                    onLogPeriod: {
                        viewModel.isPresentingPeriodSheet = true
                    },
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

                InsightsScreen(settings: settings, records: records)
                    .tag(AppViewModel.Tab.insights)
                    .tabItem {
                        Label(AppViewModel.Tab.insights.title, systemImage: AppViewModel.Tab.insights.symbolName)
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
        #if DEBUG
        .sheet(isPresented: $showingPredictionDebug) {
            PredictionDebugPanelView()
        }
        #endif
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
            healthKitManager.startBackgroundObservers()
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
        .onAppear {
            PredictionDebug.counter("CycleFlowRootView.appear")
        }
        .predictionDebugRenderProbe("CycleFlowRootView")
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
                DispatchQueue.main.async { [weak self, weak viewController] in
                    guard let self, let viewController else {
                        return
                    }
                    self.installIfNeeded(from: viewController)
                }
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
