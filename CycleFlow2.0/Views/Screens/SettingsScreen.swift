import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import UIKit

struct SettingsScreen: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @Environment(CloudKitSyncMonitor.self) private var cloudKitSyncMonitor
    @Environment(PurchaseManager.self) private var purchaseManager
    @Query(sort: \BodyMetric.date, order: .reverse) private var metrics: [BodyMetric]
    @Query(sort: \WorkoutEntry.date, order: .reverse) private var workouts: [WorkoutEntry]
    @Query(sort: \CycleRecord.startDate, order: .reverse) private var records: [CycleRecord]

    let settings: CycleSettings
    let entries: [CycleEntry]
    let healthKitManager: HealthKitManager
    private let clueDataImporter = ClueDataImporter()
    private let calculator = CycleCalculator()
    private let dataExportService = DataExportService()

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
    @State private var isPreparingExport = false
    @State private var isShowingExportWarning = false
    @State private var exportShareItem: ExportShareItem?
    @State private var exportErrorMessage: String?
    @State private var notificationAlertState: NotificationAlertState?

    #if DEBUG
    @State private var isShowingResetOnboardingAlert = false
    @State private var isShowingFullResetAlert = false
    #endif
    @State private var isShowingPaywall = false
    @State private var isShowingDataTransparency = false

    private enum PendingHealthAction {
        case enableSync
        case previewImport
        case importWorkouts
        case importWeights
        case loadRecovery
    }

    private struct NotificationAlertState: Identifiable {
        let id = UUID()
        let title: String
        let message: String
        let showsSettingsButton: Bool
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppDesign.Spacing.sectionSpacing) {
                    // MARK: - App Status & Profile Header
                    headerSection
                        .premiumEntrance()

                    // MARK: - Premium Status
                    premiumSection
                        .premiumEntrance(delay: 0.05)

                    // MARK: - Core Settings
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.elementSpacing) {
                        Text(String(localized: "settings.group.cycle"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .textCase(nil)
                            .padding(.leading, 4)
                        
                        VStack(spacing: 0) {
                            NavigationLink {
                                CalculationSettingsView(settings: settings, records: records, calculator: calculator)
                            } label: {
                                SettingsIconLabel(
                                    title: String(localized: "settings.section.calculation"),
                                    subtitle: settings.calculationMode.localizedName,
                                    icon: "calendar.badge.plus",
                                    color: .accentColor
                                )
                                .padding(.vertical, 14)
                                .padding(.horizontal, 16)
                            }
                            
                            Divider().padding(.leading, 56)

                            NavigationLink {
                                HealthDataSettingsView(
                                    settings: settings,
                                    entries: entries,
                                    records: records,
                                    metrics: metrics,
                                    workouts: workouts,
                                    healthKitManager: healthKitManager,
                                    clueDataImporter: clueDataImporter,
                                    isLoadingImportPreview: $isLoadingImportPreview,
                                    isLoadingCluePreview: $isLoadingCluePreview,
                                    isImportingWorkouts: $isImportingWorkouts,
                                    isImportingWeights: $isImportingWeights,
                                    isLoadingRecoverySnapshot: $isLoadingRecoverySnapshot,
                                    lastImportCount: $lastImportCount,
                                    lastWorkoutImportCount: $lastWorkoutImportCount,
                                    lastWeightImportCount: $lastWeightImportCount,
                                    recoverySnapshot: $recoverySnapshot,
                                    clueImportStatusMessage: $clueImportStatusMessage,
                                    importPreview: $importPreview,
                                    clueImportPreview: $clueImportPreview,
                                    isShowingClueFileImporter: $isShowingClueFileImporter,
                                    beginImportPreviewFlow: beginImportPreviewFlow,
                                    beginWorkoutImportFlow: beginWorkoutImportFlow,
                                    beginWeightImportFlow: beginWeightImportFlow,
                                    beginRecoveryLoadFlow: beginRecoveryLoadFlow
                                )
                            } label: {
                                SettingsIconLabel(
                                    title: String(localized: "settings.section.healthData"),
                                    subtitle: healthStatusSubtitle,
                                    icon: "heart.text.square.fill",
                                    color: .red
                                )
                                .padding(.vertical, 14)
                                .padding(.horizontal, 16)
                            }

                            Divider().padding(.leading, 56)

                            cloudKitSyncRow
                        }
                        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
                    }
                    .premiumEntrance(delay: 0.1)

                    // MARK: - Preferences
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.elementSpacing) {
                        Text(String(localized: "settings.group.app"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .textCase(nil)
                            .padding(.leading, 4)
                        
                        VStack(spacing: 0) {
                            @Bindable var bindableSettings = settings

                            Menu {
                                ForEach(TrainingGoal.allCases) { goal in
                                    Button {
                                        settings.trainingGoal = goal
                                    } label: {
                                        Label(goal.localizedName, systemImage: goal.icon)
                                    }
                                }
                            } label: {
                                SettingsIconLabel(
                                    title: String(localized: "settings.trainingGoal", defaultValue: "Trainingsfokus"),
                                    subtitle: settings.trainingGoal.localizedName,
                                    icon: settings.trainingGoal.icon,
                                    color: .blue
                                )
                                .padding(.vertical, 14)
                                .padding(.horizontal, 16)
                            }
                            .tint(.primary)

                            Divider().padding(.leading, 56)

                            Toggle(isOn: $bindableSettings.notificationsEnabled) {
                                SettingsIconLabel(
                                    title: String(localized: "settings.notifications"),
                                    icon: "bell.badge.fill",
                                    color: .orange
                                )
                            }
                            .padding(.vertical, 12)
                            .padding(.horizontal, 16)
                            .onChange(of: settings.notificationsEnabled) { _, isEnabled in
                                guard isEnabled else {
                                    return
                                }

                                Task { @MainActor in
                                    switch await NotificationManager.shared.requestAuthorization() {
                                    case .authorized:
                                        do {
                                            try await NotificationManager.shared.scheduleCycleNotifications(settings: settings, records: records)
                                        } catch {
                                            settings.notificationsEnabled = false
                                            notificationAlertState = NotificationAlertState(
                                                title: String(
                                                    localized: "settings.notifications.scheduleFailed.title",
                                                    defaultValue: "Benachrichtigungen konnten nicht aktiviert werden"
                                                ),
                                                message: error.localizedDescription,
                                                showsSettingsButton: false
                                            )
                                            AppDesign.Haptics.error()
                                        }
                                    case .denied:
                                        settings.notificationsEnabled = false
                                        notificationAlertState = NotificationAlertState(
                                            title: String(
                                                localized: "settings.notifications.permissionDenied.title",
                                                defaultValue: "Benachrichtigungen sind deaktiviert"
                                            ),
                                            message: String(
                                                localized: "settings.notifications.permissionDenied.body",
                                                defaultValue: "Benachrichtigungen wurden in den Systemeinstellungen deaktiviert. Oeffne Einstellungen, um CycleFlow den Zugriff zu erlauben."
                                            ),
                                            showsSettingsButton: true
                                        )
                                        AppDesign.Haptics.error()
                                    case .failed:
                                        settings.notificationsEnabled = false
                                        notificationAlertState = NotificationAlertState(
                                            title: String(
                                                localized: "settings.notifications.requestFailed.title",
                                                defaultValue: "Benachrichtigungen konnten nicht angefragt werden"
                                            ),
                                            message: String(
                                                localized: "settings.notifications.requestFailed.body",
                                                defaultValue: "Die Berechtigung für Benachrichtigungen konnte gerade nicht abgefragt werden. Bitte versuche es erneut."
                                            ),
                                            showsSettingsButton: false
                                        )
                                        AppDesign.Haptics.error()
                                    }
                                }
                            }
                            
                            Divider().padding(.leading, 56)

                            Button {
                                isShowingTodayLayoutSheet = true
                            } label: {
                                SettingsIconLabel(
                                    title: String(localized: "settings.todayLayout.title"),
                                    subtitle: String(
                                        format: String(localized: "settings.todayLayout.visibleValue"),
                                        locale: .current,
                                        settings.visibleTodaySections.count,
                                        TodaySection.defaultOrder.count
                                    ),
                                    icon: "square.grid.2x2.fill",
                                    color: .blue
                                )
                                .padding(.vertical, 14)
                                .padding(.horizontal, 16)
                            }
                            .buttonStyle(.plain)

                            Divider().padding(.leading, 56)

                            Button {
                                openAppSettings()
                            } label: {
                                SettingsIconLabel(
                                    title: String(localized: "settings.language.title", defaultValue: "Sprache"),
                                    subtitle: String(localized: "settings.language.subtitle", defaultValue: "Öffnet iOS-Einstellungen"),
                                    icon: "globe",
                                    color: .indigo
                                )
                                .padding(.vertical, 14)
                                .padding(.horizontal, 16)
                            }
                            .buttonStyle(.plain)
                        }
                        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
                    }
                    .premiumEntrance(delay: 0.2)

                    // MARK: - Data Export
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.elementSpacing) {
                        Text(String(localized: "settings.group.data"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .textCase(nil)
                            .padding(.leading, 4)

                        VStack(spacing: 0) {
                            Button {
                                isShowingExportWarning = true
                            } label: {
                                HStack {
                                    SettingsIconLabel(
                                        title: String(localized: "settings.exportData.title"),
                                        subtitle: String(localized: "settings.exportData.subtitle"),
                                        icon: "square.and.arrow.up.fill",
                                        color: .teal
                                    )
                                    Spacer()
                                    if isPreparingExport {
                                        ProgressView()
                                    }
                                }
                                .padding(.vertical, 14)
                                .padding(.horizontal, 16)
                            }
                            .buttonStyle(.plain)
                            .disabled(isPreparingExport)
                        }
                        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))

                        Text(String(localized: "settings.exportData.body"))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .padding(.leading, 4)
                    }
                    .premiumEntrance(delay: 0.25)

                    // MARK: - Datenschutz & Vertrauen
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.elementSpacing) {
                        Text(String(localized: "settings.group.privacy", defaultValue: "Datenschutz & Vertrauen"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .textCase(nil)
                            .padding(.leading, 4)

                        VStack(spacing: 0) {
                            Button {
                                isShowingDataTransparency = true
                            } label: {
                                SettingsIconLabel(
                                    title: String(localized: "settings.transparency.title", defaultValue: "Was die App über dich weiß"),
                                    subtitle: String(localized: "settings.transparency.subtitle", defaultValue: "Lokal, HealthKit, Empfehlungen"),
                                    icon: "lock.shield.fill",
                                    color: .green
                                )
                                .padding(.vertical, 14)
                                .padding(.horizontal, 16)
                            }
                            .buttonStyle(.plain)
                        }
                        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
                    }
                    .premiumEntrance(delay: 0.22)

                    // MARK: - Information
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.elementSpacing) {
                        Text(String(localized: "settings.group.info"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .textCase(nil)
                            .padding(.leading, 4)
                        
                        VStack(spacing: 0) {
                            NavigationLink {
                                DisclaimerView()
                            } label: {
                                SettingsIconLabel(
                                    title: String(localized: "settings.disclaimerTitle"),
                                    icon: "info.circle.fill",
                                    color: .gray
                                )
                                .padding(.vertical, 14)
                                .padding(.horizontal, 16)
                            }
                            
                            Divider().padding(.leading, 56)
                            
                            HStack {
                                SettingsIconLabel(
                                    title: String(localized: "settings.version"),
                                    icon: "number",
                                    color: .secondary.opacity(0.3)
                                )
                                Spacer()
                                Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 14)
                            .padding(.horizontal, 16)
                        }
                        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
                    }
                    .premiumEntrance(delay: 0.3)

                    #if DEBUG
                    // MARK: - Debug
                    VStack(alignment: .leading, spacing: AppDesign.Spacing.elementSpacing) {
                        Text("DEBUG")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .textCase(nil)
                            .padding(.leading, 4)

                        VStack(spacing: 0) {
                            Button(role: .destructive) {
                                isShowingResetOnboardingAlert = true
                            } label: {
                                SettingsIconLabel(
                                    title: String(localized: "settings.resetOnboarding.title", defaultValue: "Onboarding zurücksetzen"),
                                    subtitle: String(localized: "settings.resetOnboarding.subtitle", defaultValue: "Startet den Einrichtungsfluss neu"),
                                    icon: "arrow.counterclockwise",
                                    color: .red
                                )
                                .padding(.vertical, 14)
                                .padding(.horizontal, 16)
                            }
                            .buttonStyle(.plain)

                            Divider().padding(.leading, 56)

                            Button(role: .destructive) {
                                isShowingFullResetAlert = true
                            } label: {
                                SettingsIconLabel(
                                    title: String(localized: "settings.fullReset.title", defaultValue: "Lokale Daten zurücksetzen"),
                                    subtitle: String(localized: "settings.fullReset.subtitle", defaultValue: "Löscht Einträge, Workouts, Gewichts-Daten und Zyklen"),
                                    icon: "trash.fill",
                                    color: .red
                                )
                                .padding(.vertical, 14)
                                .padding(.horizontal, 16)
                            }
                            .buttonStyle(.plain)
                        }
                        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous))
                    }
                    .premiumEntrance(delay: 0.35)
                    #endif
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.vertical, 16)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle(String(localized: "tab.settings"))
            .navigationBarTitleDisplayMode(.large)
        }
        .task(id: settings.healthKitSyncEnabled) {
            refreshHealthStatus()
            if healthKitManager.canAttemptReadData {
                await loadRecoverySnapshot()
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                refreshHealthStatus()
                if healthKitManager.canAttemptReadData {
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
        .sheet(isPresented: $isShowingPaywall) {
            PaywallSheet()
        }
        .sheet(isPresented: $isShowingDataTransparency) {
            DataTransparencySheet(
                onExport: { isShowingExportWarning = true },
                onDelete: {
                    #if DEBUG
                    isShowingFullResetAlert = true
                    #endif
                }
            )
        }
        .sheet(isPresented: $isShowingTodayLayoutSheet) {
            TodayLayoutSheet(settings: settings)
        }
        .sheet(item: $exportShareItem, onDismiss: clearExportShareItem) { shareItem in
            ActivityView(activityItems: [shareItem.url])
        }
        .alert(
            dataExportService.warningCopy.title,
            isPresented: $isShowingExportWarning
        ) {
            Button(dataExportService.warningCopy.cancelTitle, role: .cancel) {}
            Button(dataExportService.warningCopy.confirmTitle) {
                prepareDataExport()
            }
        } message: {
            Text(dataExportService.warningCopy.message)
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
        .alert(
            String(localized: "settings.exportData.errorTitle"),
            isPresented: Binding(
                get: { exportErrorMessage != nil },
                set: { isPresented in
                    if isPresented == false {
                        exportErrorMessage = nil
                    }
                }
            )
        ) {
            Button(String(localized: "common.ok"), role: .cancel) {
                exportErrorMessage = nil
            }
        } message: {
            Text(exportErrorMessage ?? "")
        }
        .alert(
            notificationAlertState?.title ?? "",
            isPresented: Binding(
                get: { notificationAlertState != nil },
                set: { isPresented in
                    if isPresented == false {
                        notificationAlertState = nil
                    }
                }
            ),
            presenting: notificationAlertState
        ) { alertState in
            if alertState.showsSettingsButton {
                Button(String(localized: "settings.openSettings")) {
                    openAppSettings()
                    notificationAlertState = nil
                }
            }
            Button(String(localized: "common.ok"), role: .cancel) {
                notificationAlertState = nil
            }
        } message: { alertState in
            Text(alertState.message)
        }
        #if DEBUG
        .alert(
            String(localized: "settings.resetOnboarding.confirmTitle", defaultValue: "Onboarding zurücksetzen?"),
            isPresented: $isShowingResetOnboardingAlert
        ) {
            Button(String(localized: "settings.resetOnboarding.confirm", defaultValue: "Zurücksetzen"), role: .destructive) {
                settings.onboardingCompleted = false
                try? modelContext.save()
            }
            Button(String(localized: "sheet.log.cancel", defaultValue: "Abbrechen"), role: .cancel) {}
        } message: {
            Text(String(localized: "settings.resetOnboarding.message", defaultValue: "Du kehrst direkt zum Onboarding zurück. Bestehende Daten bleiben erhalten."))
        }
        .alert(
            String(localized: "settings.fullReset.confirmTitle", defaultValue: "Lokale Daten zurücksetzen?"),
            isPresented: $isShowingFullResetAlert
        ) {
            Button(String(localized: "settings.fullReset.confirm", defaultValue: "Löschen"), role: .destructive) {
                for record in records { modelContext.delete(record) }
                for entry in entries { modelContext.delete(entry) }
                for workout in workouts { modelContext.delete(workout) }
                for metric in metrics { modelContext.delete(metric) }
                settings.onboardingCompleted = false
                settings.healthKitSyncEnabled = false
                settings.notificationsEnabled = false
                settings.manualCycleLength = nil
                settings.manualPeriodDuration = nil
                settings.todaySectionOrder = TodaySection.defaultOrder
                settings.hiddenTodaySections = []
                try? modelContext.save()
            }
            Button(String(localized: "sheet.log.cancel", defaultValue: "Abbrechen"), role: .cancel) {}
        } message: {
            Text(String(localized: "settings.fullReset.message", defaultValue: "Dies löscht alle lokalen Daten und setzt das Onboarding zurück. HealthKit-Sync wird deaktiviert. Diese Aktion kann nicht rückgängig gemacht werden."))
        }
        #endif
    }

    // MARK: - CloudKit Sync Status Row

    @ViewBuilder private var cloudKitSyncRow: some View {
        switch cloudKitSyncMonitor.status {
        case .cloudKit(let lastSync):
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.green.opacity(0.15))
                        .frame(width: 32, height: 32)
                    Image(systemName: "checkmark.icloud.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.green)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(String(localized: "settings.icloud.active", defaultValue: "iCloud-Backup aktiv"))
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                    if let date = lastSync {
                        Text(String(format: String(localized: "settings.icloud.lastSync", defaultValue: "Zuletzt synchronisiert %@"), date.formatted(.relative(presentation: .named))))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text(String(localized: "settings.icloud.syncing", defaultValue: "Synchronisierung läuft…"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)

        case .iCloudUnavailable:
            Button {
                openURL(URL(string: UIApplication.openSettingsURLString)!)
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.orange.opacity(0.15))
                            .frame(width: 32, height: 32)
                        Image(systemName: "icloud.slash.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.orange)
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(String(localized: "settings.icloud.unavailable.title", defaultValue: "Nicht mit iCloud angemeldet"))
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                        Text(String(localized: "settings.icloud.unavailable.hint", defaultValue: "Melde dich bei iCloud an für automatische Sicherung."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer()
                    Image(systemName: "arrow.up.right.square")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
            }
            .tint(.primary)

        case .localFallback:
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.orange.opacity(0.15))
                        .frame(width: 32, height: 32)
                    Image(systemName: "exclamationmark.icloud.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.orange)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(String(localized: "settings.icloud.localFallback.title", defaultValue: "Nur lokale Speicherung"))
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                    Text(String(localized: "settings.icloud.localFallback.hint", defaultValue: "Daten werden nicht gesichert — iCloud konnte nicht initialisiert werden."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)

        case .inMemoryFallback:
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color.red.opacity(0.15))
                        .frame(width: 32, height: 32)
                    Image(systemName: "xmark.icloud.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.red)
                }
                VStack(alignment: .leading, spacing: 1) {
                    Text(String(localized: "settings.icloud.inMemory.title", defaultValue: "Kein Speicher — Daten gehen verloren"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.red)
                    Text(String(localized: "settings.icloud.inMemory.hint", defaultValue: "Kritisch: Weder iCloud noch lokaler Speicher konnten initialisiert werden. Starte die App neu."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 16)
        }
    }

    // MARK: - Premium Section

    private var premiumSection: some View {
        Group {
            if purchaseManager.isPremium {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.purple.opacity(0.15))
                            .frame(width: 40, height: 40)
                        Image(systemName: "crown.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.purple, .pink],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "settings.premium.active.title", defaultValue: "CycleFlow Premium"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                        Text(String(localized: "settings.premium.active.subtitle", defaultValue: "Alle Analysen & Features freigeschaltet"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                        .font(.title3)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(
                    AppDesign.Palette.cardBackground,
                    in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                        .strokeBorder(Color.purple.opacity(0.25), lineWidth: 1)
                }
            } else {
                Button {
                    isShowingPaywall = true
                } label: {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.purple.opacity(0.12))
                                .frame(width: 40, height: 40)
                            Image(systemName: "crown.fill")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.purple)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(String(localized: "settings.premium.cta.title", defaultValue: "CycleFlow Premium freischalten"))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.leading)
                            Text(String(localized: "settings.premium.cta.subtitle", defaultValue: "Muster-Analysen, Zyklusvergleich, Datenexport & mehr"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(
                        AppDesign.Palette.cardBackground,
                        in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
                            .strokeBorder(Color.purple.opacity(0.2), lineWidth: 1)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Header Component

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.accentColor.gradient)
                        .frame(width: 58, height: 58)
                    
                    Image(systemName: "person.fill")
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "settings.profile.defaultName"))
                        .font(.title3.weight(.bold))
                        .multilineTextAlignment(.leading)
                    
                    Text(String(localized: "settings.profile.status"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
                
            HStack(spacing: 10) {
                headerStatItem(
                    title: String(localized: "settings.stats.cycles"),
                    value: "\(records.count)"
                )
                headerStatItem(
                    title: String(localized: "settings.stats.entries"),
                    value: "\(entries.count)"
                )
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            AppDesign.Palette.cardBackground,
            in: RoundedRectangle(cornerRadius: AppDesign.Radius.card, style: .continuous)
        )
    }

    private func headerStatItem(title: String, value: String) -> some View {
        HStack(spacing: 10) {
            Text(value)
                .font(.headline.weight(.semibold))
                .foregroundStyle(.primary)

            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.85)
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppDesign.Palette.elevatedBackground, in: RoundedRectangle(cornerRadius: AppDesign.Radius.element, style: .continuous))
    }

    private var healthStatusSubtitle: String {
        switch healthKitManager.authorizationState {
        case .authorized:
            return String(localized: "settings.healthStatus.authorized")
        case .denied:
            return String(
                localized: "settings.healthStatus.partial",
                defaultValue: "Nur teilweise freigegeben oder Schreibzugriff fehlt."
            )
        case .unavailable:
            return String(localized: "settings.healthStatus.unavailable")
        case .unknown:
            return String(localized: "settings.healthStatus.unknown")
        }
    }

    // MARK: - Logic & Actions

    private func handleHealthPrimerPrimaryAction() async {
        switch healthKitManager.authorizationState {
        case .authorized:
            isShowingHealthPrimer = false
            await continuePendingHealthAction()
        case .unknown:
            await healthKitManager.requestAuthorizationIfNeeded()
            isShowingHealthPrimer = false
            if pendingHealthAction == .enableSync {
                if healthKitManager.authorizationState == .authorized {
                    await continuePendingHealthAction()
                } else {
                    settings.healthKitSyncEnabled = false
                    pendingHealthAction = nil
                }
            } else if healthKitManager.canAttemptReadData {
                await continuePendingHealthAction()
            } else {
                pendingHealthAction = nil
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
            if !healthKitManager.canAttemptReadData { break }
            await loadImportPreview()
        case .importWorkouts:
            if !healthKitManager.canAttemptReadData { break }
            await importWorkouts()
        case .importWeights:
            if !healthKitManager.canAttemptReadData { break }
            await importWeightMetrics()
        case .loadRecovery:
            if !healthKitManager.canAttemptReadData { break }
            await loadRecoverySnapshot()
        case .none:
            break
        }

        pendingHealthAction = nil
    }

    private func beginImportPreviewFlow() async {
        refreshHealthStatus()

        switch healthKitManager.authorizationState {
        case .authorized, .denied:
            await loadImportPreview()
        case .unknown, .unavailable:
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
        case .authorized, .denied:
            await importWorkouts()
        case .unknown, .unavailable:
            pendingHealthAction = .importWorkouts
            isShowingHealthPrimer = true
        }
    }

    private func prepareDataExport() {
        isPreparingExport = true
        defer { isPreparingExport = false }

        do {
            let url = try dataExportService.exportFileURL(
                modelContext: modelContext,
                settings: settings
            )
            exportShareItem = ExportShareItem(url: url)
        } catch {
            exportErrorMessage = error.localizedDescription
        }
    }

    private func clearExportShareItem() {
        guard let url = exportShareItem?.url else {
            exportShareItem = nil
            return
        }

        try? FileManager.default.removeItem(at: url)
        exportShareItem = nil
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

    private func beginWeightImportFlow() async {
        refreshHealthStatus()

        switch healthKitManager.authorizationState {
        case .authorized, .denied:
            await importWeightMetrics()
        case .unknown, .unavailable:
            pendingHealthAction = .importWeights
            isShowingHealthPrimer = true
        }
    }

    private func importWeightMetrics() async {
        isImportingWeights = true
        lastWeightImportCount = await healthKitManager.importBodyMetrics(
            modelContext: modelContext,
            settings: settings,
            records: records,
            existingMetrics: metrics
        )
        isImportingWeights = false
    }

    private func beginRecoveryLoadFlow() async {
        refreshHealthStatus()

        switch healthKitManager.authorizationState {
        case .authorized, .denied:
            await loadRecoverySnapshot()
        case .unknown, .unavailable:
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

        if healthKitManager.authorizationState == .denied {
            settings.healthKitSyncEnabled = false
        }

        if healthKitManager.authorizationState == .unavailable {
            settings.healthKitSyncEnabled = false
            recoverySnapshot = nil
        }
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
}

// MARK: - Sub-Views

private struct CalculationSettingsView: View {
    let settings: CycleSettings
    let records: [CycleRecord]
    let calculator: CycleCalculator

    var body: some View {
        List {
            Section {
                Text(String(localized: "settings.calculation.body"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .listRowBackground(Color.clear)

            Section(String(localized: "settings.calculation.title")) {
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
                .listRowSeparator(.hidden)
                .padding(.vertical, 4)

                Text(settings.calculationMode.localizedDescription)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section(String(localized: "settings.calculation.effectiveValues")) {
                RecoveryMetricRow(
                    title: String(localized: "settings.calculation.currentCycleLength"),
                    value: durationLabel(value: effectiveCycleLength)
                )
                RecoveryMetricRow(
                    title: String(localized: "settings.calculation.currentPeriodDuration"),
                    value: durationLabel(value: effectivePeriodDuration)
                )
            }

            if settings.calculationMode == .manual {
                Section(String(localized: "settings.calculation.manualSettings")) {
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
        }
        .navigationTitle(String(localized: "settings.section.calculation"))
        .navigationBarTitleDisplayMode(.inline)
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

    private func durationLabel(value: Int) -> String {
        String(format: String(localized: "settings.calculation.daysValue"), locale: .current, value)
    }
}

private struct HealthDataSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL
    
    let settings: CycleSettings
    let entries: [CycleEntry]
    let records: [CycleRecord]
    let metrics: [BodyMetric]
    let workouts: [WorkoutEntry]
    let healthKitManager: HealthKitManager
    let clueDataImporter: ClueDataImporter

    @Binding var isLoadingImportPreview: Bool
    @Binding var isLoadingCluePreview: Bool
    @Binding var isImportingWorkouts: Bool
    @Binding var isImportingWeights: Bool
    @Binding var isLoadingRecoverySnapshot: Bool
    @Binding var lastImportCount: Int?
    @Binding var lastWorkoutImportCount: Int?
    @Binding var lastWeightImportCount: Int?
    @Binding var recoverySnapshot: HealthKitManager.RecoverySnapshot?
    @Binding var clueImportStatusMessage: String?
    @Binding var importPreview: HealthKitManager.ImportPreview?
    @Binding var clueImportPreview: ClueDataImporter.ImportPreview?
    @Binding var isShowingClueFileImporter: Bool

    let beginImportPreviewFlow: () async -> Void
    let beginWorkoutImportFlow: () async -> Void
    let beginWeightImportFlow: () async -> Void
    let beginRecoveryLoadFlow: () async -> Void

    var body: some View {
        List {
            Section {
                Toggle(isOn: healthSyncBinding) {
                    SettingsIconLabel(
                        title: String(localized: "settings.healthSync"),
                        subtitle: authorizationDescription,
                        icon: "heart.fill",
                        color: .red
                    )
                }
                
                if healthKitManager.authorizationState == .denied {
                    Button(String(localized: "settings.openSettings")) {
                        openAppSettings()
                    }
                    .font(.subheadline.weight(.semibold))
                }
            } footer: {
                Text(String(localized: "settings.healthSync.description"))
            }

            Section {
                Button {
                    Task { await beginImportPreviewFlow() }
                } label: {
                    HStack {
                        SettingsIconLabel(
                            title: String(localized: "settings.importHealthButton"),
                            icon: "applelogo",
                            color: .black
                        )
                        Spacer()
                        if isLoadingImportPreview {
                            ProgressView()
                        }
                    }
                }
                .disabled(isLoadingImportPreview || healthKitManager.authorizationState == .unavailable)

                Button {
                    clueImportStatusMessage = nil
                    isShowingClueFileImporter = true
                } label: {
                    HStack {
                        SettingsIconLabel(
                            title: String(localized: "settings.importClueButton"),
                            icon: "arrow.down.doc.fill",
                            color: .accentColor
                        )
                        Spacer()
                        if isLoadingCluePreview {
                            ProgressView()
                        }
                    }
                }
                .disabled(isLoadingCluePreview)

                if let lastImportCount {
                    Text(importResultDescription(for: lastImportCount))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if let clueImportStatusMessage {
                    Text(clueImportStatusMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text(String(localized: "settings.dataImportTitle"))
            } footer: {
                Text(String(localized: "settings.dataImportBody"))
            }

            Section {
                Button {
                    Task { await beginWorkoutImportFlow() }
                } label: {
                    HStack {
                        SettingsIconLabel(
                            title: String(localized: "settings.workoutImportButton"),
                            icon: "figure.run",
                            color: .green
                        )
                        Spacer()
                        if isImportingWorkouts {
                            ProgressView()
                        }
                    }
                }
                .disabled(isImportingWorkouts || healthKitManager.authorizationState == .unavailable)

                HStack {
                    Text(String(localized: "settings.workoutImportCountHeader"))
                    Spacer()
                    Text("\(workouts.count)")
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)

                if let lastWorkoutImportCount {
                    Text(workoutImportResultDescription(for: lastWorkoutImportCount))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text(String(localized: "settings.workoutImportTitle"))
            } footer: {
                Text(String(localized: "settings.workoutImportBody"))
            }

            Section {
                Button {
                    Task { await beginWeightImportFlow() }
                } label: {
                    HStack {
                        SettingsIconLabel(
                            title: String(localized: "settings.weightImportButton"),
                            icon: "scalemass.fill",
                            color: .blue
                        )
                        Spacer()
                        if isImportingWeights {
                            ProgressView()
                        }
                    }
                }
                .disabled(isImportingWeights || healthKitManager.authorizationState == .unavailable)

                HStack {
                    Text(String(localized: "settings.weightImportCountHeader"))
                    Spacer()
                    Text("\(metrics.count)")
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)

                if let lastWeightImportCount {
                    Text(weightImportResultDescription(for: lastWeightImportCount))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text(String(localized: "settings.weightImportTitle"))
            } footer: {
                Text(String(localized: "settings.weightImportBody"))
            }

            Section {
                if isLoadingRecoverySnapshot {
                    HStack {
                        Spacer()
                        ProgressView()
                        Spacer()
                    }
                    .padding()
                } else if let recoverySnapshot {
                    RecoveryMetricRow(title: String(localized: "settings.recovery.sleep"), value: formattedHours(recoverySnapshot.averageSleepHours))
                    RecoveryMetricRow(title: String(localized: "settings.recovery.restingHeartRate"), value: formattedBPM(recoverySnapshot.restingHeartRate))
                    RecoveryMetricRow(title: String(localized: "settings.recovery.hrv"), value: formattedMilliseconds(recoverySnapshot.heartRateVariability))
                    RecoveryMetricRow(title: String(localized: "settings.recovery.temperature"), value: formattedTemperature(recoverySnapshot.temperatureDeltaCelsius))
                    
                    HStack {
                        Text(String(localized: "settings.recovery.temperatureConfirmation"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Image(systemName: recoverySnapshot.isLutealTemperatureConfirmed ? "checkmark.circle.fill" : "questionmark.circle.fill")
                            .foregroundStyle(recoverySnapshot.isLutealTemperatureConfirmed ? .green : .secondary)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(String(localized: "settings.recovery.empty"))
                            .font(.footnote)
                            .foregroundStyle(.secondary)

                        Button {
                            Task { await beginRecoveryLoadFlow() }
                        } label: {
                            Label(
                                String(localized: "settings.recovery.load", defaultValue: "Schlafdaten & HRV laden"),
                                systemImage: "heart.text.square.fill"
                            )
                            .font(.subheadline.weight(.semibold))
                        }
                        .tint(.pink)
                    }
                }
            } header: {
                HStack {
                    Text(String(localized: "settings.recoveryTitle"))
                    Spacer()
                    Button {
                        Task { await beginRecoveryLoadFlow() }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            } footer: {
                Text(String(localized: "settings.recovery.body"))
            }
        }
        .navigationTitle(String(localized: "settings.section.healthData"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private var healthSyncBinding: Binding<Bool> {
        Binding(
            get: { settings.healthKitSyncEnabled },
            set: { newValue in
                if newValue {
                    healthKitManager.refreshAuthorizationState()
                    if healthKitManager.authorizationState == .authorized {
                        settings.healthKitSyncEnabled = true
                    }
                } else {
                    settings.healthKitSyncEnabled = false
                }
            }
        )
    }

    private var authorizationDescription: String {
        switch healthKitManager.authorizationState {
        case .unknown: return String(localized: "settings.healthStatus.unknown")
        case .unavailable: return String(localized: "settings.healthStatus.unavailable")
        case .authorized: return String(localized: "settings.healthStatus.authorized")
        case .denied:
            return String(
                localized: "settings.healthStatus.partial",
                defaultValue: "Nur teilweise freigegeben oder Schreibzugriff fehlt."
            )
        }
    }

    private func importResultDescription(for count: Int) -> String {
        count == 0 ? String(localized: "settings.importHealthResultEmpty") : String(format: String(localized: "settings.importHealthResultCount"), locale: .current, count)
    }

    private func workoutImportResultDescription(for count: Int) -> String {
        count == 0 ? String(localized: "settings.workoutImportResultEmpty") : String(format: String(localized: "settings.workoutImportResultCount"), locale: .current, count)
    }

    private func weightImportResultDescription(for count: Int) -> String {
        count == 0 ? String(localized: "settings.weightImportResultEmpty") : String(format: String(localized: "settings.weightImportResultCount"), locale: .current, count)
    }

    private func formattedHours(_ value: Double?) -> String {
        guard let value else { return "--" }
        return String(format: String(localized: "settings.recovery.hoursFormat"), locale: .current, value)
    }

    private func formattedBPM(_ value: Double?) -> String {
        guard let value else { return "--" }
        return String(format: String(localized: "settings.recovery.bpmFormat"), locale: .current, value)
    }

    private func formattedMilliseconds(_ value: Double?) -> String {
        guard let value else { return "--" }
        return String(format: String(localized: "settings.recovery.msFormat"), locale: .current, value)
    }

    private func formattedTemperature(_ value: Double?) -> String {
        guard let value else { return "--" }
        return String(format: String(localized: "settings.recovery.temperatureFormat"), locale: .current, value)
    }

    private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}

private struct DisclaimerView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .center, spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.orange.opacity(0.14))
                            .frame(width: 52, height: 52)

                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(.orange)
                    }

                    Text(String(localized: "settings.disclaimerTitle"))
                        .font(.title2.weight(.bold))
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 24)

                VStack(alignment: .leading, spacing: 16) {
                    Text(String(localized: "settings.disclaimerBody"))
                        .font(.body)
                        .lineSpacing(4)
                    
                    Text(String(localized: "settings.disclaimer.extra"))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(AppDesign.Spacing.screenPadding)
        }
        .background(AppDesign.Palette.screenBackground)
        .navigationTitle(String(localized: "settings.disclaimerTitle"))
        .navigationBarTitleDisplayMode(.inline)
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

// MARK: - Helper Components

private struct SettingsIconLabel: View {
    let title: String
    var subtitle: String? = nil
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(color)
                    .frame(width: 32, height: 32)
                
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
                
                if let subtitle {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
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

private struct ExportShareItem: Identifiable {
    let url: URL

    var id: String {
        url.absoluteString
    }
}

private struct ActivityView: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {
        uiViewController.completionWithItemsHandler = { _, _, _, _ in }
    }
}
