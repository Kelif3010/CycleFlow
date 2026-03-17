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
            if let settings = settingsList.first {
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
        .task(id: "\(settingsList.count)-\(records.count)") {
            appViewModel.bootstrapIfNeeded(
                settings: settingsList,
                records: records,
                modelContext: modelContext
            )
        }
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
        .modelContainer(for: [CycleEntry.self, CycleSettings.self, CycleRecord.self, WorkoutEntry.self, WeightEntry.self], inMemory: true)
}
