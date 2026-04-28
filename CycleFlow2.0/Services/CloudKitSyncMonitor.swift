import Foundation
import Observation
import CoreData
import OSLog

/// Tracks CloudKit sync status and exposes it for display in the UI.
/// Subscribes to `NSPersistentCloudKitContainer.eventChangedNotification` (fired by SwiftData's
/// CloudKit integration) to update the last-sync timestamp after each successful sync cycle.
@MainActor
@Observable
final class CloudKitSyncMonitor {
    enum Status {
        /// iCloud is signed in and CloudKit sync is active.
        case cloudKit(lastSync: Date?)
        /// CloudKit init failed at startup; data is saved locally but not synced.
        case localFallback
        /// Both CloudKit and local storage failed; data is in-memory only — will be lost on quit.
        case inMemoryFallback
        /// iCloud is not available on this device (not signed in or restrictions active).
        case iCloudUnavailable
    }

    var status: Status

    private let logger = Logger(subsystem: "Ken.CycleFlow2", category: "CloudKitSync")
    // NotificationCenter observer tokens are opaque handles, not observable state.
    // Keep this out of Observation tracking and manage its concurrency manually so deinit
    // can unregister cleanly under Swift 6.
    @ObservationIgnored
    nonisolated(unsafe) private var notificationToken: NSObjectProtocol?

    init(storageMode: AppModelContainer.StorageMode) {
        switch storageMode {
        case .cloudKit:
            // Avoid synchronous iCloud account lookups during launch.
            // AppModelContainer already preflights CloudKit support.
            status = .cloudKit(lastSync: nil)
        case .local:
            logger.warning("CloudKitSyncMonitor starting in local-fallback mode")
            status = .localFallback
        case .inMemory:
            logger.fault("CloudKitSyncMonitor starting in in-memory mode — no data persistence")
            status = .inMemoryFallback
        }

        guard storageMode == .cloudKit else { return }

        notificationToken = NotificationCenter.default.addObserver(
            forName: NSPersistentCloudKitContainer.eventChangedNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let event = notification.userInfo?[
                NSPersistentCloudKitContainer.eventNotificationUserInfoKey
            ] as? NSPersistentCloudKitContainer.Event else {
                return
            }

            let succeeded = event.succeeded
            let endDate = event.endDate
            let errorDescription = event.error?.localizedDescription

            Task { @MainActor [weak self] in
                self?.handleSyncEvent(
                    succeeded: succeeded,
                    endDate: endDate,
                    errorDescription: errorDescription
                )
            }
        }
    }

    deinit {
        if let token = notificationToken {
            NotificationCenter.default.removeObserver(token)
        }
    }

    // MARK: - Private

    private func handleSyncEvent(
        succeeded: Bool,
        endDate: Date?,
        errorDescription: String?
    ) {
        if succeeded {
            logger.info("CloudKit sync succeeded (endDate: \(endDate?.description ?? "nil", privacy: .public))")
            status = .cloudKit(lastSync: endDate)
        } else if let errorDescription {
            logger.error("CloudKit sync event error: \(errorDescription, privacy: .public)")
            // Transient sync errors do not change the mode — log only.
        }
    }
}
