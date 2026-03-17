import SwiftUI
import SwiftData
import UIKit

struct CycleFlowRootView: View {
    @Environment(\.modelContext) private var modelContext

    let appViewModel: AppViewModel
    let settings: CycleSettings
    let records: [CycleRecord]
    let entries: [CycleEntry]

    @State private var healthKitManager = HealthKitManager()
    @State private var todayViewModel = TodayViewModel()
    @State private var calendarResetToken = 0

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
                    healthKitManager: healthKitManager
                ) {
                    viewModel.isPresentingPeriodSheet = true
                } onLogWorkout: {
                    viewModel.isPresentingWorkoutSheet = true
                } onLogWeight: {
                    viewModel.isPresentingWeightSheet = true
                }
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

                SettingsScreen(
                    settings: settings,
                    entries: entries,
                    healthKitManager: healthKitManager
                )
                    .tag(AppViewModel.Tab.settings)
                    .tabItem {
                        Label(AppViewModel.Tab.settings.title, systemImage: AppViewModel.Tab.settings.symbolName)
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
        }
        .sheet(isPresented: $viewModel.isPresentingPeriodSheet) {
            PeriodLogSheet {
                todayViewModel.makeDraft()
            } onSave: { draft in
                await todayViewModel.save(
                    draft: draft,
                    modelContext: modelContext,
                    settings: settings,
                    records: records,
                    healthKitManager: healthKitManager
                )
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $viewModel.isPresentingWorkoutSheet) {
            WorkoutLogSheet {
                todayViewModel.makeWorkoutDraft()
            } onSave: { draft in
                await todayViewModel.saveWorkout(
                    draft: draft,
                    modelContext: modelContext,
                    settings: settings,
                    records: records
                )
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $viewModel.isPresentingWeightSheet) {
            WeightLogSheet {
                todayViewModel.makeWeightDraft()
            } onSave: { draft in
                await todayViewModel.saveWeight(
                    draft: draft,
                    modelContext: modelContext,
                    settings: settings,
                    records: records
                )
            }
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .task(id: refreshKey) {
            todayViewModel.update(settings: settings, records: records, entries: entries)
            if settings.healthKitSyncEnabled {
                await healthKitManager.requestAuthorizationIfNeeded()
            }
        }
    }

    private var refreshKey: String {
        [
            settings.calculationModeRaw,
            settings.lastPeriodStartDate.ISO8601Format(),
            "\(settings.manualCycleLength ?? 0)",
            "\(settings.manualPeriodDuration ?? 0)",
            "\(records.count)",
            "\(entries.count)",
        ].joined(separator: "-")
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
