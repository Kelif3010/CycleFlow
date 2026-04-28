import Foundation
import SwiftData
import OSLog

private let logger = Logger(subsystem: "Ken.CycleFlow2", category: "ModelContainer")

enum AppModelContainer {
    private static let storeSidecarSuffixes = ["", "-wal", "-shm"]
    private static let appGroupIdentifier = "group.Ken.CycleFlow"
    private static let storeFileName = "default.store"
    private static var makeCallCount = 0
    /// Cached container for the main app process.
    /// Background extensions (AppIntents, BackgroundRefreshHandler) run in separate
    /// processes and will create their own instance — that is correct behaviour.
    private static var _sharedContainer: ModelContainer?

    enum StorageMode {
        case cloudKit
        case local
        case inMemory
    }

    static let cloudKitIdentifier = "iCloud.Ken.CycleFlow2"

    /// Storage mode resolved during the last call to `make()`.
    private(set) static var lastStorageMode: StorageMode = .cloudKit

    static func make(
        source: String = #function,
        fileID: String = #fileID,
        line: Int = #line
    ) -> ModelContainer {
        makeCallCount += 1
        if let cached = _sharedContainer {
            logger.notice(
                "ModelContainer.make returning cached container call=\(makeCallCount, privacy: .public) source=\(source, privacy: .public)"
            )
            return cached
        }
        logger.notice(
            "ModelContainer.make invoked call=\(makeCallCount, privacy: .public) source=\(source, privacy: .public) file=\(fileID, privacy: .public) line=\(line, privacy: .public)"
        )

        let schema = Schema([
            CycleEntry.self,
            CycleSettings.self,
            CycleRecord.self,
            WorkoutEntry.self,
            BodyMetric.self,
            DailyHealthContext.self,
        ])
        let storeURL = resolvedStoreURL()

        if shouldAttemptCloudKitStartup() {
            do {
                let cloudConfiguration = ModelConfiguration(
                    schema: schema,
                    url: storeURL,
                    cloudKitDatabase: .private(cloudKitIdentifier)
                )
                let container = try ModelContainer(for: schema, configurations: [cloudConfiguration])
                applyCompleteFileProtectionIfPossible(to: container)
                logger.info(
                    "ModelContainer ready — CloudKit sync active (\(cloudKitIdentifier, privacy: .public)) call=\(makeCallCount, privacy: .public)"
                )
                lastStorageMode = .cloudKit
                _sharedContainer = container
                return container
            } catch {
                logger.error(
                    "CloudKit ModelContainer failed: \(error.localizedDescription, privacy: .public). Falling back to local storage."
                )
            }
        }

        do {
            let localConfiguration = ModelConfiguration(
                schema: schema,
                url: storeURL,
                cloudKitDatabase: .none
            )
            let container = try ModelContainer(for: schema, configurations: [localConfiguration])
            applyCompleteFileProtectionIfPossible(to: container)
            logger.warning("ModelContainer ready — local-only mode (no CloudKit sync).")
            lastStorageMode = .local
            _sharedContainer = container
            return container
        } catch {
            logger.fault("Local ModelContainer also failed: \(error.localizedDescription, privacy: .public). Using in-memory storage — DATA WILL NOT BE PERSISTED.")
            let inMemoryConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            lastStorageMode = .inMemory
            return try! ModelContainer(for: schema, configurations: [inMemoryConfiguration])
        }
    }

    private static func resolvedStoreURL(fileManager: FileManager = .default) -> URL {
        do {
            if let appGroupURL = fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) {
                let appGroupStoreDirectory = appGroupURL
                    .appendingPathComponent("Library", isDirectory: true)
                    .appendingPathComponent("Application Support", isDirectory: true)
                try fileManager.createDirectory(
                    at: appGroupStoreDirectory,
                    withIntermediateDirectories: true
                )
                return appGroupStoreDirectory.appendingPathComponent(storeFileName, isDirectory: false)
            }

            logger.warning("App Group container unavailable. Falling back to app sandbox Application Support.")
        } catch {
            logger.error("Failed to prepare App Group store directory: \(error.localizedDescription, privacy: .public). Falling back to app sandbox Application Support.")
        }

        let appSupportDirectory = (try? fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )) ?? fileManager.temporaryDirectory

        return appSupportDirectory.appendingPathComponent(storeFileName, isDirectory: false)
    }

    private static func applyCompleteFileProtectionIfPossible(to container: ModelContainer) {
        let fileManager = FileManager.default

        for configuration in container.configurations where configuration.isStoredInMemoryOnly == false {
            let directoryURL = configuration.url.deletingLastPathComponent()

            if fileManager.fileExists(atPath: directoryURL.path) {
                do {
                    try fileManager.setAttributes(
                        [.protectionKey: FileProtectionType.complete],
                        ofItemAtPath: directoryURL.path
                    )
                } catch {
                    logger.error("Failed to set complete file protection on store directory: \(error.localizedDescription, privacy: .public)")
                }
            }

            for candidateURL in protectedStoreURLs(for: configuration.url)
            where fileManager.fileExists(atPath: candidateURL.path) {
                do {
                    try fileManager.setAttributes(
                        [.protectionKey: FileProtectionType.complete],
                        ofItemAtPath: candidateURL.path
                    )
                } catch {
                    logger.error("Failed to set complete file protection on store file \(candidateURL.lastPathComponent, privacy: .private): \(error.localizedDescription, privacy: .public)")
                }
            }
        }
    }

    private static func protectedStoreURLs(for storeURL: URL) -> [URL] {
        storeSidecarSuffixes.map { suffix in
            guard suffix.isEmpty == false else {
                return storeURL
            }

            return URL(fileURLWithPath: storeURL.path + suffix)
        }
    }

    private static func shouldAttemptCloudKitStartup() -> Bool {
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.environment["CYCLEFLOW_ENABLE_CLOUDKIT_SIMULATOR"] != "1" {
            logger.notice(
                "CloudKit disabled on simulator. Set CYCLEFLOW_ENABLE_CLOUDKIT_SIMULATOR=1 to force-enable for signed simulator builds."
            )
            return false
        }
        #endif

        return true
    }
}
