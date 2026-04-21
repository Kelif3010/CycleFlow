import Foundation
@preconcurrency import UserNotifications
import Observation

// MARK: - Errors

private enum NotificationSchedulingError: LocalizedError {
    case authorizationMissing
    case requestFailed(identifier: String)

    var errorDescription: String? {
        switch self {
        case .authorizationMissing:
            return String(
                localized: "settings.notifications.permissionDenied.body",
                defaultValue: "Benachrichtigungen wurden in den Systemeinstellungen deaktiviert. Oeffne Einstellungen, um CycleFlow den Zugriff zu erlauben."
            )
        case .requestFailed:
            return String(
                localized: "settings.notifications.scheduleFailed.body",
                defaultValue: "Mindestens eine Benachrichtigung konnte nicht geplant werden. Bitte versuche es erneut."
            )
        }
    }
}

// MARK: - NotificationManager

@MainActor
@Observable
final class NotificationManager {

    // MARK: - Deep Link Target

    enum DeepLinkTarget: String {
        case today
        case periodLog = "period-log"
    }

    // MARK: - Category & Action Identifiers (static so Delegate can access without self)

    static let dailyFocusCategoryID       = "CF_DAILY_FOCUS"
    static let periodPredictionCategoryID = "CF_PERIOD_PREDICTION"
    static let workoutFeedbackCategoryID  = "CF_WORKOUT_FEEDBACK"
    static let periodStartedActionID      = "CF_PERIOD_STARTED"
    static let openTodayActionID          = "CF_OPEN_TODAY"
    static let feedbackTooEasyActionID    = "CF_FEEDBACK_TOO_EASY"
    static let feedbackJustRightActionID  = "CF_FEEDBACK_JUST_RIGHT"
    static let feedbackTooHardActionID    = "CF_FEEDBACK_TOO_HARD"

    // MARK: - Delegate (non-isolated; accesses shared singleton via Task)

    private final class NotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
        func userNotificationCenter(
            _ center: UNUserNotificationCenter,
            didReceive response: UNNotificationResponse,
            withCompletionHandler completionHandler: @escaping () -> Void
        ) {
            let actionID = response.actionIdentifier
            let rawDeepLinkTarget = response.notification.request.content.userInfo["cycleflow_screen"] as? String

            Task { @MainActor in
                let manager = NotificationManager.shared
                switch actionID {
                case NotificationManager.periodStartedActionID:
                    manager.pendingDeepLinkTarget = .periodLog
                case NotificationManager.openTodayActionID:
                    manager.pendingDeepLinkTarget = .today
                case NotificationManager.feedbackTooEasyActionID:
                    manager.pendingFeedbackKind = .tooEasy
                    manager.pendingDeepLinkTarget = .today
                case NotificationManager.feedbackJustRightActionID:
                    manager.pendingFeedbackKind = .justRight
                    manager.pendingDeepLinkTarget = .today
                case NotificationManager.feedbackTooHardActionID:
                    manager.pendingFeedbackKind = .tooHard
                    manager.pendingDeepLinkTarget = .today
                default:
                    if let rawDeepLinkTarget,
                       let target = NotificationManager.DeepLinkTarget(rawValue: rawDeepLinkTarget) {
                        manager.pendingDeepLinkTarget = target
                    }
                }
            }
            completionHandler()
        }

        func userNotificationCenter(
            _ center: UNUserNotificationCenter,
            willPresent notification: UNNotification,
            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
        ) {
            completionHandler([.banner, .sound])
        }
    }

    // MARK: - Singleton

    static let shared = NotificationManager()

    // MARK: - Properties

    private let center = UNUserNotificationCenter.current()
    private let notificationDelegate = NotificationDelegate()
    private let calculator = CycleCalculator()
    private var lastScheduleSignature: String?

    var isAuthorized: Bool = false
    /// Set by the delegate when a notification is tapped. Cleared by the observer after handling.
    var pendingDeepLinkTarget: DeepLinkTarget? = nil
    /// Set when a feedback notification action is tapped. Cleared after handling.
    var pendingFeedbackKind: DecisionFeedbackKind? = nil

    // MARK: - Init

    private init() {
        registerNotificationCategories()
        refreshAuthorizationStatus()
    }

    // MARK: - Category Registration

    private func registerNotificationCategories() {
        let periodStartedAction = UNNotificationAction(
            identifier: Self.periodStartedActionID,
            title: String(localized: "notification.action.periodStarted", defaultValue: "Periode gestartet ✓"),
            options: .foreground
        )
        let periodCategory = UNNotificationCategory(
            identifier: Self.periodPredictionCategoryID,
            actions: [periodStartedAction],
            intentIdentifiers: [],
            options: []
        )

        let openTodayAction = UNNotificationAction(
            identifier: Self.openTodayActionID,
            title: String(localized: "notification.action.openToday", defaultValue: "CycleFlow öffnen"),
            options: .foreground
        )
        let dailyCategory = UNNotificationCategory(
            identifier: Self.dailyFocusCategoryID,
            actions: [openTodayAction],
            intentIdentifiers: [],
            options: []
        )

        let feedbackTooEasyAction = UNNotificationAction(
            identifier: Self.feedbackTooEasyActionID,
            title: String(localized: "notification.action.feedbackTooEasy", defaultValue: "Zu leicht"),
            options: .foreground
        )
        let feedbackJustRightAction = UNNotificationAction(
            identifier: Self.feedbackJustRightActionID,
            title: String(localized: "notification.action.feedbackJustRight", defaultValue: "Genau richtig"),
            options: .foreground
        )
        let feedbackTooHardAction = UNNotificationAction(
            identifier: Self.feedbackTooHardActionID,
            title: String(localized: "notification.action.feedbackTooHard", defaultValue: "Zu intensiv"),
            options: .foreground
        )
        let workoutFeedbackCategory = UNNotificationCategory(
            identifier: Self.workoutFeedbackCategoryID,
            actions: [feedbackTooEasyAction, feedbackJustRightAction, feedbackTooHardAction],
            intentIdentifiers: [],
            options: []
        )

        center.setNotificationCategories([periodCategory, dailyCategory, workoutFeedbackCategory])
        center.delegate = notificationDelegate
    }

    // MARK: - Authorization

    func refreshAuthorizationStatus() {
        Task {
            let settings = await center.notificationSettings()
            self.isAuthorized = settings.authorizationStatus == .authorized
            PredictionDebug.event(
                "notifications.authorization.refreshed",
                metadata: [
                    "authorized": self.isAuthorized ? "1" : "0",
                ],
                logger: PredictionLog.notifications
            )
        }
    }

    func requestAuthorization() async -> AuthorizationRequestResult {
        do {
            let success = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            self.isAuthorized = success
            PredictionDebug.event(
                "notifications.authorization.requested",
                metadata: [
                    "authorized": success ? "1" : "0",
                ],
                logger: PredictionLog.notifications,
                level: .info
            )
            return success ? .authorized : .denied
        } catch {
            self.isAuthorized = false
            PredictionDebug.event(
                "notifications.authorization.failed",
                metadata: [:],
                logger: PredictionLog.notifications,
                level: .error
            )
            return .failed
        }
    }

    enum AuthorizationRequestResult {
        case authorized
        case denied
        case failed
    }

    // MARK: - Schedule Cycle Notifications

    func scheduleCycleNotifications(settings: CycleSettings, records: [CycleRecord]) async throws {
        guard settings.notificationsEnabled else {
            PredictionDebug.counter("NotificationManager.schedule.skippedDisabled")
            return
        }

        guard isAuthorized else {
            PredictionDebug.counter("NotificationManager.schedule.skippedUnauthorized")
            throw NotificationSchedulingError.authorizationMissing
        }

        var schedulingError: Error?

        await PredictionDebug.measure("NotificationManager.scheduleCycleNotifications") {
            let nextPeriodWindow = calculator.nextPeriodWindow(settings: settings, records: records)
            let nextOvulationWindow = calculator.nextOvulationWindow(settings: settings, records: records)

            let cycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
            let periodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
            let today = Calendar.current.startOfDay(for: .now)
            let currentCycleDay = calculator.cycleDay(
                from: settings.lastPeriodStartDate,
                cycleLength: cycleLength,
                referenceDate: today
            )

            let scheduleSignature = makeScheduleSignature(
                settings: settings,
                nextPeriodWindow: nextPeriodWindow,
                nextOvulationWindow: nextOvulationWindow,
                cycleDay: currentCycleDay
            )

            guard scheduleSignature != lastScheduleSignature else {
                PredictionDebug.counter("NotificationManager.schedule.skippedSignature")
                return
            }

            center.removeAllPendingNotificationRequests()
            do {
                // Daily personalized morning notifications (14 days)
                try await scheduleDailyFocusNotifications(
                    settings: settings,
                    records: records,
                    cycleLength: cycleLength,
                    periodDuration: periodDuration
                )

                // Period prediction with interactive action
                if let nextPeriodWindow {
                    try await scheduleUpcomingPeriodNotification(window: nextPeriodWindow)
                }

                // Power window alert
                if let nextOvulationWindow {
                    try await schedulePowerWindowNotification(ovulationWindow: nextOvulationWindow)
                }

                // Luteal mood notification
                if let nextOvulationWindow {
                    try await scheduleLutealMoodNotification(ovulationWindow: nextOvulationWindow)
                }
            } catch {
                PredictionDebug.event(
                    "notifications.scheduled.failed",
                    metadata: [
                        "periodWindow": describe(window: nextPeriodWindow),
                        "ovulationWindow": describe(window: nextOvulationWindow),
                    ],
                    logger: PredictionLog.notifications,
                    level: .error
                )
                schedulingError = error
                return
            }

            lastScheduleSignature = scheduleSignature
            PredictionDebug.event(
                "notifications.scheduled",
                metadata: [
                    "signature": scheduleSignature,
                    "cycleDay": "\(currentCycleDay)",
                    "periodWindow": describe(window: nextPeriodWindow),
                    "ovulationWindow": describe(window: nextOvulationWindow),
                ],
                logger: PredictionLog.notifications,
                level: .info
            )
            PredictionDebug.snapshot(
                source: "NotificationManager.schedule",
                settings: settings,
                records: records
            )
        }

        if let schedulingError {
            throw schedulingError
        }
    }

    // MARK: - Private Schedule Helpers

    /// Schedules 14 individual morning notifications with the correct phase and cycle day for each day.
    private func scheduleDailyFocusNotifications(
        settings: CycleSettings,
        records: [CycleRecord],
        cycleLength: Int,
        periodDuration: Int
    ) async throws {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        for dayOffset in 0..<14 {
            guard let date = calendar.date(byAdding: .day, value: dayOffset, to: today) else { continue }
            let cycleDay = calculator.cycleDay(
                from: settings.lastPeriodStartDate,
                cycleLength: cycleLength,
                referenceDate: date
            )
            let phase = calculator.phase(
                cycleDay: cycleDay,
                periodDuration: periodDuration,
                cycleLength: cycleLength
            )
            let isPowerWindow = calculator.isPowerWindow(cycleDay: cycleDay, cycleLength: cycleLength)

            let content = UNMutableNotificationContent()
            content.title = dailyFocusTitle(cycleDay: cycleDay, phase: phase, isPowerWindow: isPowerWindow)
            content.body = dailyFocusBody(phase: phase, isPowerWindow: isPowerWindow)
            content.sound = .default
            content.categoryIdentifier = Self.dailyFocusCategoryID
            content.userInfo = ["cycleflow_screen": DeepLinkTarget.today.rawValue]

            var components = calendar.dateComponents([.year, .month, .day], from: date)
            components.hour = 8
            components.minute = 0

            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(
                identifier: "daily_focus_\(dayOffset)",
                content: content,
                trigger: trigger
            )
            try await addRequest(request)
        }
    }

    private func dailyFocusTitle(cycleDay: Int, phase: CyclePhase, isPowerWindow: Bool) -> String {
        let decisionLabel: String
        switch (isPowerWindow, phase) {
        case (true, _):
            decisionLabel = String(localized: "notification.daily.decision.push", defaultValue: "Push")
        case (_, .menstruation):
            decisionLabel = String(localized: "notification.daily.decision.recovery", defaultValue: "Recovery")
        case (_, .luteal):
            decisionLabel = String(localized: "notification.daily.decision.moderate", defaultValue: "Moderat")
        default:
            decisionLabel = String(localized: "notification.daily.decision.build", defaultValue: "Aufbau")
        }
        return "Tag \(cycleDay) — \(decisionLabel)"
    }

    private func dailyFocusBody(phase: CyclePhase, isPowerWindow: Bool) -> String {
        if isPowerWindow {
            return String(
                localized: "notification.daily.powerWindow.body",
                defaultValue: "Power Window aktiv. Wenn du dich stabil fuehlst, ist heute eher Platz fuer Intensitaet."
            )
        }
        switch phase {
        case .menstruation:
            return String(
                localized: "notification.daily.menstruation.body",
                defaultValue: "Heute passt eher Ruhe, Mobilitaet oder ein bewusst leichterer Reiz."
            )
        case .follicular:
            return String(
                localized: "notification.daily.follicular.body",
                defaultValue: "Die Signale sprechen eher fuer Aufbau. Mehr Volumen kann heute gut passen."
            )
        case .ovulation:
            return String(
                localized: "notification.daily.ovulation.body",
                defaultValue: "Heute wirkt Intensitaet oft stimmig. Wenn du dich gut fuehlst, darf es anspruchsvoller werden."
            )
        case .luteal:
            return String(
                localized: "notification.daily.luteal.body",
                defaultValue: "Heute passt meist mehr Kontrolle als Haerte. Technik und planbares Volumen sind oft die bessere Wahl."
            )
        }
    }

    private func scheduleUpcomingPeriodNotification(window: CycleCalculator.PredictionWindow) async throws {
        let calendar = Calendar.current
        guard let targetDate = calendar.date(byAdding: .day, value: -2, to: window.earliestDate),
              targetDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = String(localized: "notification.period.title", defaultValue: "Periode in 2 Tagen")
        content.body = String(localized: "notification.period.body", defaultValue: "Deine Periode kommt voraussichtlich in 2 Tagen. Schon gestartet?")
        content.sound = .default
        content.categoryIdentifier = Self.periodPredictionCategoryID
        content.userInfo = ["cycleflow_screen": DeepLinkTarget.periodLog.rawValue]

        let components = calendar.dateComponents([.year, .month, .day], from: targetDate)
        var scheduleComponents = components
        scheduleComponents.hour = 9

        let trigger = UNCalendarNotificationTrigger(dateMatching: scheduleComponents, repeats: false)
        let request = UNNotificationRequest(identifier: "period_preview", content: content, trigger: trigger)
        try await addRequest(request)
    }

    private func schedulePowerWindowNotification(ovulationWindow: CycleCalculator.PredictionWindow) async throws {
        let calendar = Calendar.current
        guard let targetDate = calendar.date(byAdding: .day, value: -4, to: ovulationWindow.centerDate),
              targetDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = String(localized: "notification.power.title", defaultValue: "Power Window in Sicht")
        content.body = String(localized: "notification.power.body", defaultValue: "In den naechsten 3 Tagen liegt voraussichtlich dein Power Window. Gute Zeit fuer schwere, saubere Saetze, ohne Zwang auf PRs.")
        content.sound = .default
        content.categoryIdentifier = Self.dailyFocusCategoryID
        content.userInfo = ["cycleflow_screen": DeepLinkTarget.today.rawValue]

        let components = calendar.dateComponents([.year, .month, .day], from: targetDate)
        var scheduleComponents = components
        scheduleComponents.hour = 10

        let trigger = UNCalendarNotificationTrigger(dateMatching: scheduleComponents, repeats: false)
        let request = UNNotificationRequest(identifier: "power_window", content: content, trigger: trigger)
        try await addRequest(request)
    }

    /// Fires on the evening after ovulation ends — day 1 of luteal phase.
    private func scheduleLutealMoodNotification(ovulationWindow: CycleCalculator.PredictionWindow) async throws {
        let calendar = Calendar.current
        // Luteal starts ~1 day after ovulation center
        guard let lutealStart = calendar.date(byAdding: .day, value: 2, to: ovulationWindow.centerDate),
              lutealStart > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = String(localized: "notification.luteal.title", defaultValue: "Lutealphase gestartet")
        content.body = String(localized: "notification.luteal.body", defaultValue: "Heisshunger oder Stimmungsschwankungen koennen jetzt haeufiger auftreten. Progesteron veraendert oft Grundumsatz und Koerpertemperatur.")
        content.sound = .default
        content.categoryIdentifier = Self.dailyFocusCategoryID
        content.userInfo = ["cycleflow_screen": DeepLinkTarget.today.rawValue]

        let components = calendar.dateComponents([.year, .month, .day], from: lutealStart)
        var scheduleComponents = components
        scheduleComponents.hour = 18

        let trigger = UNCalendarNotificationTrigger(dateMatching: scheduleComponents, repeats: false)
        let request = UNNotificationRequest(identifier: "luteal_mood", content: content, trigger: trigger)
        try await addRequest(request)
    }

    // MARK: - Workout Feedback Notification

    /// Schedules a one-time feedback notification for 18:30 today if:
    /// - notifications are authorized
    /// - current time is before 18:30
    /// - no feedback notification for today has been scheduled yet
    func scheduleTodayFeedbackNotification() async {
        guard isAuthorized else { return }
        let calendar = Calendar.current
        let now = Date()
        guard var components = Optional(calendar.dateComponents([.year, .month, .day], from: now)) else { return }
        components.hour = 18
        components.minute = 30
        guard let fireDate = calendar.date(from: components), fireDate > now else { return }

        let content = UNMutableNotificationContent()
        content.title = String(localized: "notification.feedback.title", defaultValue: "Wie war das Training?")
        content.body = String(localized: "notification.feedback.body", defaultValue: "War die Trainingsempfehlung passend für dich?")
        content.sound = .default
        content.categoryIdentifier = Self.workoutFeedbackCategoryID
        content.userInfo = ["cycleflow_screen": DeepLinkTarget.today.rawValue]

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: "workout_feedback_today",
            content: content,
            trigger: trigger
        )
        try? await addRequest(request)
        PredictionDebug.counter("NotificationManager.feedbackNotification.scheduled")
    }

    // MARK: - Shared Helpers

    private func addRequest(_ request: UNNotificationRequest) async throws {
        let identifier = request.identifier
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            center.add(request) { error in
                if error != nil {
                    PredictionDebug.event(
                        "notifications.request.failed",
                        metadata: [
                            "identifier": identifier,
                        ],
                        logger: PredictionLog.notifications,
                        level: .error
                    )
                    continuation.resume(throwing: NotificationSchedulingError.requestFailed(identifier: identifier))
                    return
                }

                PredictionDebug.event(
                    "notifications.request.added",
                    metadata: [
                        "identifier": identifier,
                    ],
                    logger: PredictionLog.notifications
                )
                continuation.resume(returning: ())
            }
        }
    }

    private func makeScheduleSignature(
        settings: CycleSettings,
        nextPeriodWindow: CycleCalculator.PredictionWindow?,
        nextOvulationWindow: CycleCalculator.PredictionWindow?,
        cycleDay: Int
    ) -> String {
        [
            settings.notificationsEnabled ? "1" : "0",
            isAuthorized ? "1" : "0",
            "\(cycleDay)",
            describe(window: nextPeriodWindow),
            describe(window: nextOvulationWindow),
        ].joined(separator: "|")
    }

    private func describe(window: CycleCalculator.PredictionWindow?) -> String {
        guard let window else { return "-" }
        return [
            window.earliestDate.formatted(.dateTime.year().month().day()),
            window.latestDate.formatted(.dateTime.year().month().day()),
            window.confidence.rawValue,
        ].joined(separator: ":")
    }
}
