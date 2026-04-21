import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \CycleSettings.createdAt) private var settingsList: [CycleSettings]
    @Query(sort: \CycleRecord.startDate, order: .reverse) private var records: [CycleRecord]
    @Query(sort: \CycleEntry.date, order: .reverse) private var entries: [CycleEntry]
    @State private var appViewModel = AppViewModel()

    init() {}

    var body: some View {
        Group {
            if let settings = activeSettings {
                if settings.onboardingCompleted {
                    CycleFlowRootView(
                        appViewModel: appViewModel,
                        settings: settings,
                        records: records,
                        entries: entries
                    )
                } else {
                    OnboardingView(
                        appViewModel: appViewModel,
                        settings: settings,
                        records: records
                    )
                }
            } else {
                BootstrapSplashView()
            }
        }
        .task(id: bootstrapRefreshKey) {
            PredictionDebug.counter("ContentView.bootstrap.task")
            PredictionDebug.event(
                "bootstrap.task.triggered",
                metadata: [
                    "settingsCount": "\(settingsList.count)",
                    "recordCount": "\(records.count)",
                    "entryCount": "\(entries.count)",
                ],
                logger: PredictionLog.lifecycle
            )

            PredictionDebug.measure("ContentView.bootstrap.task.run") {
                appViewModel.bootstrapIfNeeded(
                    settings: settingsList,
                    records: records,
                    modelContext: modelContext
                )
            }
        }
        .onAppear {
            PredictionDebug.counter("ContentView.appear")
            AnalyticsService.shared.trackAppOpened()
        }
        .predictionDebugRenderProbe("ContentView")
    }

    private var activeSettings: CycleSettings? {
        CycleSettings.active(in: settingsList)
    }

    private var bootstrapRefreshKey: String {
        [
            settingsList.map(\.dataIntegritySignature).sorted().joined(separator: "||"),
            records.map(\.predictionStateSignature).sorted().joined(separator: "||"),
        ].joined(separator: "::")
    }
}

private struct BootstrapSplashView: View {
    var body: some View {
        ZStack {
            AnimatedPhaseBackground(phase: .follicular)

            VStack(alignment: .leading, spacing: 18) {
                Text(String(localized: "app.title"))
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                Text(String(localized: "app.loading"))
                    .font(.title3.weight(.medium))
                    .foregroundStyle(.secondary)
                ProgressView()
                    .tint(.white)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(28)
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(
            for: [CycleEntry.self, CycleSettings.self, CycleRecord.self, WorkoutEntry.self, BodyMetric.self, DailyHealthContext.self],
            inMemory: true
        )
}
