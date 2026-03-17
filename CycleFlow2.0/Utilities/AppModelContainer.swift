import SwiftData

enum AppModelContainer {
    static let cloudKitIdentifier = "iCloud.Ken.CycleFlow2"

    static func make() -> ModelContainer {
        let schema = Schema([
            CycleEntry.self,
            CycleSettings.self,
            CycleRecord.self,
            WorkoutEntry.self,
            WeightEntry.self,
        ])

        do {
            let cloudConfiguration = ModelConfiguration(
                schema: schema,
                cloudKitDatabase: .private(cloudKitIdentifier)
            )
            return try ModelContainer(for: schema, configurations: [cloudConfiguration])
        } catch {
            do {
                let localConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
                return try ModelContainer(for: schema, configurations: [localConfiguration])
            } catch {
                let inMemoryConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
                return try! ModelContainer(for: schema, configurations: [inMemoryConfiguration])
            }
        }
    }
}
