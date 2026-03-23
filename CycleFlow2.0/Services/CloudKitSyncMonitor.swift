import Foundation
import Observation
import CoreData
import OSLog

/// Tracks CloudKit sync status and exposes it for display in the UI.
/// Subscribes to `NSPersistentCloudKitContainer.eventChangedNotification` (fired by SwiftData's
/// CloudKit integration) to update the last-sync timestamp after each successful sync cycle.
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
    private var notificationToken: NSObjectProtocol?

    init(storageMode: AppModelContainer.StorageMode) {
        switch storageMode {
        case .cloudKit:
            let iCloudAvailable = FileManager.default.ubiquityIdentityToken != nil
            status = iCloudAvailable ? .cloudKit(lastSync: nil) : .iCloudUnavailable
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
            self?.handleSyncEvent(notification)
        }
    }

    deinit {
        if let token = notificationToken {
            NotificationCenter.default.removeObserver(token)
        }
    }

    // MARK: - Private

    private func handleSyncEvent(_ notification: Notification) {
        guard let event = notification.userInfo?[
            NSPersistentCloudKitContainer.eventNotificationUserInfoKey
        ] as? NSPersistentCloudKitContainer.Event else {
            return
        }

        if event.succeeded {
            logger.info("CloudKit sync succeeded (endDate: \(event.endDate?.description ?? "nil", privacy: .public))")
            status = .cloudKit(lastSync: event.endDate)
        } else if let error = event.error {
            logger.error("CloudKit sync event error: \(error.localizedDescription, privacy: .public)")
            // Transient sync errors do not change the mode — log only.
        }
    }
}
