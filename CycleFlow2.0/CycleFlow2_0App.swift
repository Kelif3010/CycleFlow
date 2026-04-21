//
//  CycleFlow2_0App.swift
//  CycleFlow2.0
//
//  Created by Ken  on 3/17/26.
//

import SwiftUI
import SwiftData
import BackgroundTasks
import StoreKit

@main
struct CycleFlow2_0App: App {
    private let sharedModelContainer: ModelContainer
    private let cloudKitSyncMonitor: CloudKitSyncMonitor
    // Owned by App so it lives for the entire process lifetime
    private var transactionListenerTask: Task<Void, Error>?

    init() {
        sharedModelContainer = AppModelContainer.make()
        cloudKitSyncMonitor = CloudKitSyncMonitor(storageMode: AppModelContainer.lastStorageMode)

        // Listen for StoreKit transactions (renewals, Family Sharing, refunds, Ask to Buy)
        transactionListenerTask = Task.detached {
            for await result in Transaction.updates {
                switch result {
                case .verified(let transaction):
                    await PurchaseManager.shared.updateEntitlements()
                    await transaction.finish()
                case .unverified(let transaction, _):
                    // Finish unverified transactions so they leave the queue.
                    // Do NOT grant entitlements — the transaction failed verification.
                    await transaction.finish()
                }
            }
        }
        _ = NotificationManager.shared

        // Register BGTask identifiers — must happen before applicationDidFinishLaunching completes
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: BackgroundRefreshHandler.taskIdentifier,
            using: nil
        ) { task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            BackgroundRefreshHandler.handleMorningRefresh(task: refreshTask)
        }

        // Schedule the first morning refresh
        BackgroundRefreshHandler.scheduleNextMorningRefresh()

        PredictionDebug.event(
            "app.launch",
            metadata: [:],
            logger: PredictionLog.lifecycle,
            level: .info
        )

        _ = AnalyticsService.shared

        #if DEBUG
        #if canImport(MetricKit)
        DebugMetricKitSubscriber.shared.subscribeIfNeeded()
        #endif
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .task {
                    await PurchaseManager.shared.updateEntitlements()
                    await PurchaseManager.shared.loadProducts()
                }
        }
        .modelContainer(sharedModelContainer)
        .environment(cloudKitSyncMonitor)
        .environment(PurchaseManager.shared)
    }
}
