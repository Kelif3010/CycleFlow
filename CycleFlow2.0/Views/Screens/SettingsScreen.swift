import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import UIKit

struct SettingsScreen: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \WorkoutEntry.date, order: .reverse) private var workouts: [WorkoutEntry]
    @Query(sort: \WeightEntry.date, order: .reverse) private var weights: [WeightEntry]
    @Query(sort: \CycleRecord.startDate, order: .reverse) private var records: [CycleRecord]

    let settings: CycleSettings
    let entries: [CycleEntry]
    let healthKitManager: HealthKitManager
    private let clueDataImporter = ClueDataImporter()
    private let calculator = CycleCalculator()

    @State private var isLoadingImportPreview = false
    @State private var isLoadingCluePreview = false
    @State private var isImportingWorkouts = false
    @State private var isImportingWeights = false
    @State private var isLoadingRecoverySnapshot = false
    @State private var lastImportCount: Int?
    @State private var lastWorkoutImportCount: Int?
    @State private var lastWeightImportCount: Int?
    @State private var pendingHealthAction: PendingHealthAction?
    @State private var isShowingHealthPrimer = false
    @State private var isShowingTodayLayoutSheet = false
    @State private var isShowingClueFileImporter = false
    @State private var importPreview: HealthKitManager.ImportPreview?
    @State private var clueImportPreview: ClueDataImporter.ImportPreview?
    @State private var recoverySnapshot: HealthKitManager.RecoverySnapshot?
    @State private var clueImportStatusMessage: String?

    private enum PendingHealthAction {
        case enableSync
        case previewImport
        case importWorkouts
        case importWeights
        case loadRecovery
    }

    var body: some View {
        @Bindable var bindableSettings = settings

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(String(localized: "settings.title"))
                        .font(.system(size: 34, weight: .bold, design: .rounded))

                    VStack(spacing: 12) {
                        Toggle(String(localized: "settings.healthSync"), isOn: healthSyncBinding)
                        Toggle(String(localized: "settings.notifications"), isOn: $bindableSettings.notificationsEnabled)
                    }
                    .padding(20)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    VStack(alignment: .leading, spacing: 14) {
                        Text(String(localized: "settings.calculation.title"))
                            .font(.headline)
                        Text(String(localized: "settings.calculation.body"))
                            .foregroundStyle(.secondary)

                        Picker(
                            String(localized: "settings.calculation.title"),
                            selection: calculationModeBinding
                        ) {
                            ForEach(CycleCalculationMode.allCases) { mode in
                                Text(mode.localizedName)
                                    .tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)

                        Text(settings.calculationMode.localizedDescription)
                            .font(.footnote.weight(.medium))
                            .foregroundStyle(.secondary)

                        RecoveryMetricRow(
                            title: String(localized: "settings.calculation.currentCycleLength"),
                            value: durationLabel(value: effectiveCycleLength)
                        )
                        RecoveryMetricRow(
                            title: String(localized: "settings.calculation.currentPeriodDuration"),
                            value: durationLabel(value: effectivePeriodDuration)
                        )

                        if settings.calculationMode == .manual {
                            Stepper(value: manualCycleLengthBinding, in: 21...45) {
                                RecoveryMetricRow(
                                    title: String(localized: "settings.calculation.manualCycleLength"),
                                    value: durationLabel(value: manualCycleLengthBinding.wrappedValue)
                                )
                            }

                            Stepper(value: manualPeriodDurationBinding, in: 1...14) {
                                RecoveryMetricRow(
                                    title: String(localized: "settings.calculation.manualPeriodDuration"),
                                    value: durationLabel(value: manualPeriodDurationBinding.wrappedValue)
                                )
                            }
                        }
                    }
                    .padding(20)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "settings.todayLayout.title"))
                            .font(.headline)
                        Text(String(localized: "settings.todayLayout.body"))
                            .foregroundStyle(.secondary)

                        RecoveryMetricRow(
                            title: String(localized: "settings.todayLayout.visibleCount"),
                            value: String(
                                format: String(localized: "settings.todayLayout.visibleValue"),
                                locale: .current,
                                settings.visibleTodaySections.count,
                                TodaySection.defaultOrder.count
                            )
                        )

                        Button {
                            isShowingTodayLayoutSheet = true
                        } label: {
                            HStack {
                                Image(systemName: "square.grid.2x2")
                                Text(String(localized: "settings.todayLayout.button"))
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(.white)
                            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                    }
                    .padding(20)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    VStack(alignment: .leading, spacing: 10) {
                        Text(String(localized: "settings.healthStatus"))
                            .font(.headline)
                        Text(authorizationDescription)
                            .foregroundStyle(.secondary)

                        if healthKitManager.authorizationState == .denied {
                            Button(String(localized: "settings.openSettings")) {
                                openAppSettings()
                            }
                            .font(.subheadline.weight(.semibold))
                        }
                    }
                    .padding(20)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "settings.dataImportTitle"))
                            .font(.headline)
                        Text(String(localized: "settings.dataImportBody"))
                            .foregroundStyle(.secondary)

                        Button {
                            Task {
                                await beginImportPreviewFlow()
                            }
                        } label: {
                            HStack {
                                if isLoadingImportPreview {
                                    ProgressView()
                                        .tint(.white)
                                }
                                Text(String(localized: "settings.importHealthButton"))
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(.white)
                            .background(buttonColor, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .disabled(isLoadingImportPreview || healthKitManager.authorizationState == .unavailable)

                        Button {
                            clueImportStatusMessage = nil
                            isShowingClueFileImporter = true
                        } label: {
                            HStack {
                                if isLoadingCluePreview {
                                    ProgressView()
                                        .tint(.white)
                                }
                                Text(String(localized: "settings.importClueButton"))
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(.white)
                            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .disabled(isLoadingCluePreview)

                        if let lastImportCount {
                            Text(importResultDescription(for: lastImportCount))
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(.secondary)
                        }

                        if let clueImportStatusMessage {
                            Text(clueImportStatusMessage)
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(20)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "settings.workoutImportTitle"))
                            .font(.headline)
                        Text(String(localized: "settings.workoutImportBody"))
                            .foregroundStyle(.secondary)

                        Text(
                            String(
                                format: String(localized: "settings.workoutImportCount"),
                                locale: .current,
                                workouts.count
                            )
                        )
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)

                        Button {
                            Task {
                                await beginWorkoutImportFlow()
                            }
                        } label: {
                            HStack {
                                if isImportingWorkouts {
                                    ProgressView()
                                        .tint(.white)
                                }
                                Text(String(localized: "settings.workoutImportButton"))
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(.white)
                            .background(buttonColor, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .disabled(isImportingWorkouts || healthKitManager.authorizationState == .unavailable)

                        if let lastWorkoutImportCount {
                            Text(workoutImportResultDescription(for: lastWorkoutImportCount))
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(20)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "settings.weightImportTitle"))
                            .font(.headline)
                        Text(String(localized: "settings.weightImportBody"))
                            .foregroundStyle(.secondary)

                        Text(
                            String(
                                format: String(localized: "settings.weightImportCount"),
                                locale: .current,
                                weights.count
                            )
                        )
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)

                        Button {
                            Task {
                                await beginWeightImportFlow()
                            }
                        } label: {
                            HStack {
                                if isImportingWeights {
                                    ProgressView()
                                        .tint(.white)
                                }
                                Text(String(localized: "settings.weightImportButton"))
                                    .fontWeight(.semibold)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(.white)
                            .background(buttonColor, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .disabled(isImportingWeights || healthKitManager.authorizationState == .unavailable)

                        if let lastWeightImportCount {
                            Text(weightImportResultDescription(for: lastWeightImportCount))
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(20)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(String(localized: "settings.recoveryTitle"))
                                .font(.headline)
                            Spacer()
                            Button(String(localized: "settings.recovery.refresh")) {
                                Task {
                                    await beginRecoveryLoadFlow()
                                }
                            }
                            .font(.footnote.weight(.semibold))
                        }

                        Text(String(localized: "settings.recovery.body"))
                            .foregroundStyle(.secondary)

                        if isLoadingRecoverySnapshot {
                            ProgressView()
                                .tint(.accentColor)
                        } else if let recoverySnapshot {
                            RecoveryMetricRow(
                                title: String(localized: "settings.recovery.sleep"),
                                value: formattedHours(recoverySnapshot.averageSleepHours)
                            )
                            RecoveryMetricRow(
                                title: String(localized: "settings.recovery.restingHeartRate"),
                                value: formattedBPM(recoverySnapshot.restingHeartRate)
                            )
                            RecoveryMetricRow(
                                title: String(localized: "settings.recovery.hrv"),
                                value: formattedMilliseconds(recoverySnapshot.heartRateVariability)
                            )
                            RecoveryMetricRow(
                                title: String(localized: "settings.recovery.temperature"),
                                value: formattedTemperature(recoverySnapshot.temperatureDeltaCelsius)
                            )
                            RecoveryMetricRow(
                                title: String(localized: "settings.recovery.temperatureConfirmation"),
                                value: recoverySnapshot.isLutealTemperatureConfirmed
                                    ? String(localized: "settings.recovery.temperatureConfirmed")
                                    : String(localized: "settings.recovery.temperatureUnconfirmed")
                            )
                        } else {
                            Text(String(localized: "settings.recovery.empty"))
                                .font(.footnote.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(20)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                    VStack(alignment: .leading, spacing: 10) {
                        Text(String(localized: "settings.disclaimerTitle"))
                            .font(.headline)
                        Text(String(localized: "settings.disclaimerBody"))
                            .foregroundStyle(.secondary)
                    }
                    .padding(20)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
                .padding(20)
            }
            .navigationTitle(String(localized: "tab.settings"))
            .navigationBarTitleDisplayMode(.inline)
        }
        .task(id: settings.healthKitSyncEnabled) {
            refreshHealthStatus()
            if healthKitManager.authorizationState == .authorized {
                await loadRecoverySnapshot()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                refreshHealthStatus()
                if healthKitManager.authorizationState == .authorized {
                    Task {
                        await loadRecoverySnapshot()
                    }
                }
            }
        }
        .sheet(isPresented: $isShowingHealthPrimer) {
            HealthPermissionPrimerSheet(
                authorizationState: healthKitManager.authorizationState,
                onPrimaryAction: {
                    Task {
                        await handleHealthPrimerPrimaryAction()
                    }
                },
                onSecondaryAction: {
                    pendingHealthAction = nil
                    isShowingHealthPrimer = false
                }
            )
        }
        .sheet(isPresented: $isShowingTodayLayoutSheet) {
            TodayLayoutSheet(settings: settings)
        }
        .sheet(item: $importPreview) { preview in
            HealthImportPreviewSheet(
                preview: preview,
                onImport: {
                    let importedCount = healthKitManager.importMenstrualFlowEntries(
                        modelContext: modelContext,
                        settings: settings,
                        existingEntries: entries,
                        existingRecords: records,
                        preview: preview
                    )
                    lastImportCount = importedCount
                    importPreview = nil
                },
                onClose: {
                    importPreview = nil
                }
            )
        }
        .sheet(item: $clueImportPreview) { preview in
            ClueImportPreviewSheet(
                preview: preview,
                onImport: {
                    let result = clueDataImporter.importData(
                        modelContext: modelContext,
                        settings: settings,
                        existingEntries: entries,
                        existingRecords: records,
                        preview: preview
                    )
                    clueImportStatusMessage = clueImportResultDescription(for: result)
                    clueImportPreview = nil
                },
                onClose: {
                    clueImportPreview = nil
                }
            )
        }
        .fileImporter(
            isPresented: $isShowingClueFileImporter,
            allowedContentTypes: [.json],
            allowsMultipleSelection: false
        ) { result in
            Task {
                await handleClueFileSelection(result)
            }
        }
    }

    private var healthSyncBinding: Binding<Bool> {
        Binding(
            get: { settings.healthKitSyncEnabled },
            set: { newValue in
                if newValue {
                    refreshHealthStatus()

                    if healthKitManager.authorizationState == .authorized {
                        settings.healthKitSyncEnabled = true
                    } else {
                        pendingHealthAction = .enableSync
                        isShowingHealthPrimer = true
                    }
                } else {
                    settings.healthKitSyncEnabled = false
                }
            }
        )
    }

    private var calculationModeBinding: Binding<CycleCalculationMode> {
        Binding(
            get: { settings.calculationMode },
            set: { newValue in
                if newValue == .manual && settings.calculationMode != .manual {
                    settings.manualCycleLength = effectiveCycleLength
                    settings.manualPeriodDuration = effectivePeriodDuration
                }

                settings.calculationMode = newValue
            }
        )
    }

    private var manualCycleLengthBinding: Binding<Int> {
        Binding(
            get: { settings.manualCycleLength ?? effectiveCycleLength },
            set: { settings.manualCycleLength = $0 }
        )
    }

    private var manualPeriodDurationBinding: Binding<Int> {
        Binding(
            get: { settings.manualPeriodDuration ?? effectivePeriodDuration },
            set: { settings.manualPeriodDuration = $0 }
        )
    }

    private var effectiveCycleLength: Int {
        calculator.effectiveCycleLength(settings: settings, records: records)
    }

    private var effectivePeriodDuration: Int {
        calculator.effectivePeriodDuration(settings: settings, records: records)
    }

    private var buttonColor: Color {
        switch healthKitManager.authorizationState {
        case .authorized, .unknown, .denied:
            return .accentColor
        case .unavailable:
            return .secondary
        }
    }

    private var authorizationDescription: String {
        switch healthKitManager.authorizationState {
        case .unknown:
            return String(localized: "settings.healthStatus.unknown")
        case .unavailable:
            return String(localized: "settings.healthStatus.unavailable")
        case .authorized:
            return String(localized: "settings.healthStatus.authorized")
        case .denied:
            return String(localized: "settings.healthStatus.denied")
        }
    }

    private func importResultDescription(for count: Int) -> String {
        if count == 0 {
            return String(localized: "settings.importHealthResultEmpty")
        }

        return String(
            format: String(localized: "settings.importHealthResultCount"),
            locale: .current,
            count
        )
    }

    private func clueImportResultDescription(for result: ClueDataImporter.ImportResult) -> String {
        if result.importedEntryCount == 0 {
            return String(localized: "settings.clueImport.result.empty")
        }

        return String(
            format: String(localized: "settings.clueImport.result.count"),
            locale: .current,
            result.importedEntryCount,
            result.createdEntryCount,
            result.updatedEntryCount,
            result.createdRecordCount
        )
    }

    private func handleHealthPrimerPrimaryAction() async {
        switch healthKitManager.authorizationState {
        case .authorized:
            isShowingHealthPrimer = false
            await continuePendingHealthAction()
        case .unknown:
            await healthKitManager.requestAuthorizationIfNeeded()
            isShowingHealthPrimer = false
            if healthKitManager.authorizationState == .authorized {
                await continuePendingHealthAction()
            } else {
                settings.healthKitSyncEnabled = false
            }
        case .denied:
            openAppSettings()
            isShowingHealthPrimer = false
        case .unavailable:
            isShowingHealthPrimer = false
        }
    }

    private func continuePendingHealthAction() async {
        switch pendingHealthAction {
        case .enableSync:
            settings.healthKitSyncEnabled = true
            await loadRecoverySnapshot()
        case .previewImport:
            await loadImportPreview()
        case .importWorkouts:
            await importWorkouts()
        case .importWeights:
            await importWeights()
        case .loadRecovery:
            await loadRecoverySnapshot()
        case .none:
            break
        }

        pendingHealthAction = nil
    }

    private func beginImportPreviewFlow() async {
        refreshHealthStatus()

        switch healthKitManager.authorizationState {
        case .authorized:
            await loadImportPreview()
        case .unknown, .denied, .unavailable:
            pendingHealthAction = .previewImport
            isShowingHealthPrimer = true
        }
    }

    private func loadImportPreview() async {
        isLoadingImportPreview = true
        importPreview = await healthKitManager.prepareMenstrualFlowImport(existingEntries: entries)
        isLoadingImportPreview = false
    }

    private func handleClueFileSelection(_ result: Result<[URL], Error>) async {
        do {
            guard let url = try result.get().first else {
                clueImportStatusMessage = String(localized: "settings.clueImport.error.file")
                return
            }

            await loadClueImportPreview(from: url)
        } catch {
            clueImportStatusMessage = String(localized: "settings.clueImport.error.file")
        }
    }

    private func loadClueImportPreview(from url: URL) async {
        isLoadingCluePreview = true
        clueImportPreview = nil

        do {
            clueImportPreview = try clueDataImporter.prepareImport(
                from: url,
                existingEntries: entries,
                existingRecords: records
            )
        } catch let error as ClueDataImporter.ImportError {
            clueImportStatusMessage = error.errorDescription
        } catch {
            clueImportStatusMessage = String(localized: "settings.clueImport.error.invalid")
        }

        isLoadingCluePreview = false
    }

    private func beginWorkoutImportFlow() async {
        refreshHealthStatus()

        switch healthKitManager.authorizationState {
        case .authorized:
            await importWorkouts()
        case .unknown, .denied, .unavailable:
            pendingHealthAction = .importWorkouts
            isShowingHealthPrimer = true
        }
    }

    private func beginWeightImportFlow() async {
        refreshHealthStatus()

        switch healthKitManager.authorizationState {
        case .authorized:
            await importWeights()
        case .unknown, .denied, .unavailable:
            pendingHealthAction = .importWeights
            isShowingHealthPrimer = true
        }
    }

    private func importWorkouts() async {
        isImportingWorkouts = true
        lastWorkoutImportCount = await healthKitManager.importWorkouts(
            modelContext: modelContext,
            settings: settings,
            records: records,
            existingWorkouts: workouts
        )
        isImportingWorkouts = false
    }

    private func importWeights() async {
        isImportingWeights = true
        lastWeightImportCount = await healthKitManager.importWeights(
            modelContext: modelContext,
            settings: settings,
            records: records,
            existingWeights: weights
        )
        isImportingWeights = false
    }

    private func beginRecoveryLoadFlow() async {
        refreshHealthStatus()

        switch healthKitManager.authorizationState {
        case .authorized:
            await loadRecoverySnapshot()
        case .unknown, .denied, .unavailable:
            pendingHealthAction = .loadRecovery
            isShowingHealthPrimer = true
        }
    }

    private func loadRecoverySnapshot() async {
        isLoadingRecoverySnapshot = true
        recoverySnapshot = await healthKitManager.fetchRecoverySnapshot(
            settings: settings,
            records: records
        )
        isLoadingRecoverySnapshot = false
    }

    private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else {
            return
        }

        openURL(url)
    }

    private func refreshHealthStatus() {
        healthKitManager.refreshAuthorizationState()

        if healthKitManager.authorizationState == .denied || healthKitManager.authorizationState == .unavailable {
            settings.healthKitSyncEnabled = false
            recoverySnapshot = nil
        }
    }

    private func workoutImportResultDescription(for count: Int) -> String {
        if count == 0 {
            return String(localized: "settings.workoutImportResultEmpty")
        }

        return String(
            format: String(localized: "settings.workoutImportResultCount"),
            locale: .current,
            count
        )
    }

    private func weightImportResultDescription(for count: Int) -> String {
        if count == 0 {
            return String(localized: "settings.weightImportResultEmpty")
        }

        return String(
            format: String(localized: "settings.weightImportResultCount"),
            locale: .current,
            count
        )
    }

    private func formattedHours(_ value: Double?) -> String {
        guard let value else {
            return String(localized: "settings.recovery.notAvailable")
        }

        return String(format: String(localized: "settings.recovery.hoursFormat"), locale: .current, value)
    }

    private func formattedBPM(_ value: Double?) -> String {
        guard let value else {
            return String(localized: "settings.recovery.notAvailable")
        }

        return String(format: String(localized: "settings.recovery.bpmFormat"), locale: .current, value)
    }

    private func formattedMilliseconds(_ value: Double?) -> String {
        guard let value else {
            return String(localized: "settings.recovery.notAvailable")
        }

        return String(format: String(localized: "settings.recovery.msFormat"), locale: .current, value)
    }

    private func formattedTemperature(_ value: Double?) -> String {
        guard let value else {
            return String(localized: "settings.recovery.notAvailable")
        }

        return String(format: String(localized: "settings.recovery.temperatureFormat"), locale: .current, value)
    }

    private func durationLabel(value: Int) -> String {
        String(
            format: String(localized: "settings.calculation.daysValue"),
            locale: .current,
            value
        )
    }
}

private struct TodayLayoutSheet: View {
    @Environment(\.dismiss) private var dismiss

    let settings: CycleSettings

    @State private var orderedSections: [TodaySection]

    init(settings: CycleSettings) {
        self.settings = settings
        _orderedSections = State(initialValue: settings.todaySectionOrder)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(String(localized: "settings.todayLayout.heroNotice"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section(String(localized: "settings.todayLayout.sorting")) {
                    ForEach(orderedSections) { section in
                        HStack(spacing: 12) {
                            Image(systemName: section.symbolName)
                                .foregroundStyle(.secondary)
                                .frame(width: 20)

                            VStack(alignment: .leading, spacing: 3) {
                                Text(section.localizedTitle)
                                Text(section.localizedDescription)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Toggle(
                                String(localized: "settings.todayLayout.visibleToggle"),
                                isOn: visibleBinding(for: section)
                            )
                            .labelsHidden()
                        }
                    }
                    .onMove(perform: move)
                }
            }
            .environment(\.editMode, .constant(.active))
            .navigationTitle(String(localized: "settings.todayLayout.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "settings.todayLayout.reset")) {
                        orderedSections = TodaySection.defaultOrder
                        settings.todaySectionOrder = TodaySection.defaultOrder
                        settings.hiddenTodaySections = []
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "sheet.log.cancel")) {
                        dismiss()
                    }
                }
            }
        }
    }

    private func visibleBinding(for section: TodaySection) -> Binding<Bool> {
        Binding(
            get: { settings.isTodaySectionHidden(section) == false },
            set: { settings.setTodaySection(section, hidden: $0 == false) }
        )
    }

    private func move(from source: IndexSet, to destination: Int) {
        orderedSections.move(fromOffsets: source, toOffset: destination)
        settings.todaySectionOrder = orderedSections
    }
}

private struct RecoveryMetricRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(value)
    }
}
