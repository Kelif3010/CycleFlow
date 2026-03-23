import Testing
@testable import CycleFlow

@Suite("AppIntents")
struct AppIntentsTests {
    @Test("CyclePhaseQuery returns all four phases")
    func cyclePhaseQueryReturnsAllFourPhases() async throws {
        let entities = try await CyclePhaseQuery().allEntities()

        #expect(entities.count == 4)
        #expect(entities.map(\.id) == CyclePhase.allCases.map(\.rawValue))
    }

    @Test("PeriodFlowIntentValue maps to the persisted flow enum")
    func periodFlowIntentValueMapsToFlowIntensity() {
        #expect(PeriodFlowIntentValue.spotting.flowIntensity == .spotting)
        #expect(PeriodFlowIntentValue.medium.flowIntensity == .medium)
        #expect(PeriodFlowIntentValue.veryHeavy.flowIntensity == .veryHeavy)
    }
}
