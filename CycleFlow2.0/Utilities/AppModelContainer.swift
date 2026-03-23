import Foundation
import SwiftData
import OSLog

private let logger = Logger(subsystem: "Ken.CycleFlow2", category: "ModelContainer")

enum AppModelContainer {
    private static let storeSidecarSuffixes = ["", "-wal", "-shm"]

    enum StorageMode {
        case cloudKit
        case local
        case inMemory
    }

    static let cloudKitIdentifier = "iCloud.Ken.CycleFlow2"

    /// Storage mode resolved during the last call to `make()`.
    private(set) static var lastStorageMode: StorageMode = .cloudKit

    static func make() -> ModelContainer {
        let schema = Schema([
            CycleEntry.self,
            CycleSettings.self,
            CycleRecord.self,
            WorkoutEntry.self,
            BodyMetric.self,
        ])

        do {
            let cloudConfiguration = ModelConfiguration(
                schema: schema,
                cloudKitDatabase: .private(cloudKitIdentifier)
            )
            let container = try ModelContainer(for: schema, configurations: [cloudConfiguration])
            applyCompleteFileProtectionIfPossible(to: container)
            logger.info("ModelContainer ready — CloudKit sync active (\(cloudKitIdentifier, privacy: .public))")
            lastStorageMode = .cloudKit
            return container
        } catch {
            logger.error("CloudKit ModelContainer failed: \(error.localizedDescription, privacy: .public). Falling back to local storage.")
            do {
                let localConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
                let container = try ModelContainer(for: schema, configurations: [localConfiguration])
                applyCompleteFileProtectionIfPossible(to: container)
                logger.warning("ModelContainer ready — local-only mode (no CloudKit sync). Reason: CloudKit init failed.")
                lastStorageMode = .local
                return container
            } catch {
                logger.fault("Local ModelContainer also failed: \(error.localizedDescription, privacy: .public). Using in-memory storage — DATA WILL NOT BE PERSISTED.")
                let inMemoryConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
                lastStorageMode = .inMemory
                return try! ModelContainer(for: schema, configurations: [inMemoryConfiguration])
            }
        }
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
}
