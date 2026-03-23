import AppIntents
import Foundation
import SwiftData

struct CyclePhaseEntity: AppEntity {
    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Zyklusphase"
    static var defaultQuery = CyclePhaseQuery()

    let id: String
    let name: String
    let trainingFocus: String
    let cycleDay: Int

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            subtitle: "Tag \(cycleDay) • \(trainingFocus)"
        )
    }

    init(phase: CyclePhase, cycleDay: Int, trainingFocus: String) {
        self.id = phase.rawValue
        self.name = phase.localizedName
        self.trainingFocus = trainingFocus
        self.cycleDay = cycleDay
    }

    init(phase: CyclePhase) {
        self.init(
            phase: phase,
            cycleDay: Self.representativeCycleDay(for: phase),
            trainingFocus: phase.trainingFocus
        )
    }

    private static func representativeCycleDay(for phase: CyclePhase) -> Int {
        switch phase {
        case .menstruation:
            return 2
        case .follicular:
            return 8
        case .ovulation:
            return 14
        case .luteal:
            return 22
        }
    }
}

struct CyclePhaseQuery: EnumerableEntityQuery {
    func entities(for identifiers: [CyclePhaseEntity.ID]) async throws -> [CyclePhaseEntity] {
        try await allEntities().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [CyclePhaseEntity] {
        try await allEntities()
    }

    func allEntities() async throws -> [CyclePhaseEntity] {
        CyclePhase.allCases.map(CyclePhaseEntity.init(phase:))
    }
}

enum PeriodFlowIntentValue: String, AppEnum {
    case spotting = "spotting"
    case light = "light"
    case medium = "medium"
    case heavy = "heavy"
    case veryHeavy = "very_heavy"

    static var typeDisplayRepresentation: TypeDisplayRepresentation = "Flow"

    static var caseDisplayRepresentations: [PeriodFlowIntentValue: DisplayRepresentation] = [
        .spotting: DisplayRepresentation(title: "Spotting"),
        .light: DisplayRepresentation(title: "Leicht"),
        .medium: DisplayRepresentation(title: "Mittel"),
        .heavy: DisplayRepresentation(title: "Stark"),
        .veryHeavy: DisplayRepresentation(title: "Sehr stark"),
    ]

    var flowIntensity: FlowIntensity {
        FlowIntensity(rawValue: rawValue) ?? .medium
    }

    var localizedName: String {
        flowIntensity.localizedName
    }
}

struct GetTodayFocusIntent: AppIntent {
    static var title: LocalizedStringResource = "Heutigen Fokus abrufen"
    static var description = IntentDescription("Zeigt die aktuelle Zyklusphase, den Zyklustag und die aktuelle Trainingsempfehlung.")
    static var openAppWhenRun = false

    func perform() async throws -> some IntentResult & ReturnsValue<CyclePhaseEntity> & ProvidesDialog {
        let entity = try await AppIntentRuntime.currentFocusEntity()
        let dialog = String(
            format: String(localized: "app.intent.todayFocus.dialog"),
            locale: .current,
            entity.name,
            entity.cycleDay,
            entity.trainingFocus
        )

        return .result(
            value: entity,
            dialog: IntentDialog(stringLiteral: dialog)
        )
    }
}

struct LogPeriodIntent: AppIntent {
    static var title: LocalizedStringResource = "Periode loggen"
    static var description = IntentDescription("Speichert fuer heute einen Periodeneintrag mit Flow-Intensitaet.")
    static var openAppWhenRun = false

    @Parameter(title: "Flow", default: .medium)
    var flow: PeriodFlowIntentValue

    static var parameterSummary: some ParameterSummary {
        Summary("Periode mit \(\.$flow) loggen")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let entity = try await AppIntentRuntime.logPeriod(flow: flow)
        let dialog = String(
            format: String(localized: "app.intent.logPeriod.dialog"),
            locale: .current,
            flow.localizedName,
            entity.name,
            entity.cycleDay,
            entity.trainingFocus
        )

        return .result(dialog: IntentDialog(stringLiteral: dialog))
    }
}

struct CycleFlowAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: GetTodayFocusIntent(),
            phrases: [
                "Wie soll ich heute trainieren in \(.applicationName)",
                "Hole meinen heutigen Fokus in \(.applicationName)",
            ],
            shortTitle: "Heutiger Fokus",
            systemImageName: "figure.strengthtraining.traditional"
        )

        AppShortcut(
            intent: LogPeriodIntent(),
            phrases: [
                "Periode loggen in \(.applicationName)",
                "Logge meine Periode in \(.applicationName)",
            ],
            shortTitle: "Periode loggen",
            systemImageName: "drop.fill"
        )
    }
}

private enum AppIntentRuntimeError: LocalizedError {
    case settingsUnavailable

    var errorDescription: String? {
        switch self {
        case .settingsUnavailable:
            return String(
                localized: "app.intent.error.settingsUnavailable",
                defaultValue: "CycleFlow ist noch nicht eingerichtet."
            )
        }
    }
}

@MainActor
private enum AppIntentRuntime {
    static func currentFocusEntity() async throws -> CyclePhaseEntity {
        if let sharedSnapshot = WidgetDataManager.shared.currentSnapshot() {
            return CyclePhaseEntity(
                phase: sharedSnapshot.phase,
                cycleDay: sharedSnapshot.cycleDay,
                trainingFocus: sharedSnapshot.trainingFocus
            )
        }

        return try liveTodayFocusEntity()
    }

    static func logPeriod(flow: PeriodFlowIntentValue) async throws -> CyclePhaseEntity {
        let container = AppModelContainer.make()
        let modelContext = container.mainContext
        let settings = try activeSettings(from: modelContext)
        let records = try fetchRecords(from: modelContext)
        var draft = PeriodLogDraft()
        draft.date = Date()
        draft.flow = flow.flowIntensity

        let viewModel = TodayViewModel()
        try await viewModel.save(
            draft: draft,
            modelContext: modelContext,
            settings: settings,
            records: records,
            healthKitManager: HealthKitManager()
        )

        return try liveTodayFocusEntity(
            modelContext: modelContext,
            settingsOverride: settings
        )
    }

    private static func liveTodayFocusEntity() throws -> CyclePhaseEntity {
        let container = AppModelContainer.make()
        return try liveTodayFocusEntity(modelContext: container.mainContext)
    }

    private static func liveTodayFocusEntity(
        modelContext: ModelContext,
        settingsOverride: CycleSettings? = nil
    ) throws -> CyclePhaseEntity {
        let settings = try settingsOverride ?? activeSettings(from: modelContext)
        let records = try fetchRecords(from: modelContext)
        let entries = try fetchEntries(from: modelContext)
        let workouts = try fetchWorkouts(from: modelContext)
        let metrics = try fetchMetrics(from: modelContext)

        let viewModel = TodayViewModel()
        viewModel.update(
            settings: settings,
            records: records,
            entries: entries,
            workouts: workouts,
            metrics: metrics
        )

        return CyclePhaseEntity(
            phase: viewModel.currentPhase,
            cycleDay: viewModel.cycleDay,
            trainingFocus: viewModel.dailyDecision?.kind.localizedTitle ?? viewModel.currentPhase.trainingFocus
        )
    }

    private static func activeSettings(from modelContext: ModelContext) throws -> CycleSettings {
        let settingsList = try modelContext.fetch(
            FetchDescriptor<CycleSettings>(
                sortBy: [SortDescriptor(\.createdAt)]
            )
        )

        guard let settings = CycleSettings.active(in: settingsList) else {
            throw AppIntentRuntimeError.settingsUnavailable
        }

        return settings
    }

    private static func fetchRecords(from modelContext: ModelContext) throws -> [CycleRecord] {
        try modelContext.fetch(
            FetchDescriptor<CycleRecord>(
                sortBy: [SortDescriptor(\.startDate, order: .reverse)]
            )
        )
    }

    private static func fetchEntries(from modelContext: ModelContext) throws -> [CycleEntry] {
        try modelContext.fetch(
            FetchDescriptor<CycleEntry>(
                sortBy: [SortDescriptor(\.date, order: .reverse)]
            )
        )
    }

    private static func fetchWorkouts(from modelContext: ModelContext) throws -> [WorkoutEntry] {
        try modelContext.fetch(
            FetchDescriptor<WorkoutEntry>(
                sortBy: [SortDescriptor(\.date, order: .reverse)]
            )
        )
    }

    private static func fetchMetrics(from modelContext: ModelContext) throws -> [BodyMetric] {
        try modelContext.fetch(
            FetchDescriptor<BodyMetric>(
                sortBy: [SortDescriptor(\.date, order: .reverse)]
            )
        )
    }
}
