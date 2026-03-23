import Foundation
import SwiftData
import Testing
@testable import CycleFlow

@Suite("InsightsViewModel Personal Insights")
struct PersonalInsightsTests {
    
    @Test("Generates RPE insight when Luteal RPE is significantly higher")
    @MainActor
    func generatesRPEInsight() {
        let viewModel = InsightsViewModel()
        let settings = CycleSettings()
        settings.lastPeriodStartDate = Date().addingTimeInterval(-20 * 24 * 3600) // Day 21 (Luteal)
        
        let workouts = [
            // Luteal workouts (High RPE)
            WorkoutEntry(date: Date(), cycleDay: 21, phaseRaw: CyclePhase.luteal.rawValue, rpe: 8),
            WorkoutEntry(date: Date(), cycleDay: 22, phaseRaw: CyclePhase.luteal.rawValue, rpe: 9),
            WorkoutEntry(date: Date(), cycleDay: 23, phaseRaw: CyclePhase.luteal.rawValue, rpe: 8),
            
            // Other workouts (Low RPE)
            WorkoutEntry(date: Date(), cycleDay: 5, phaseRaw: CyclePhase.menstruation.rawValue, rpe: 5),
            WorkoutEntry(date: Date(), cycleDay: 8, phaseRaw: CyclePhase.follicular.rawValue, rpe: 4),
            WorkoutEntry(date: Date(), cycleDay: 10, phaseRaw: CyclePhase.follicular.rawValue, rpe: 5),
            WorkoutEntry(date: Date(), cycleDay: 12, phaseRaw: CyclePhase.follicular.rawValue, rpe: 4),
            WorkoutEntry(date: Date(), cycleDay: 15, phaseRaw: CyclePhase.ovulation.rawValue, rpe: 5)
        ]
        
        viewModel.update(settings: settings, records: [], workouts: workouts, metrics: [])
        
        let rpeInsight = viewModel.personalInsights.first { $0.icon == "gauge.with.dots.needle.67percent" }
        #expect(rpeInsight != nil)
        #expect(rpeInsight?.importance == .high)
    }
    
    @Test("Generates PR insight when PRs cluster in power window")
    @MainActor
    func generatesPRInsight() {
        let viewModel = InsightsViewModel()
        let settings = CycleSettings()
        
        let workouts = [
            // PRs in Power Window (Day 11-15 for 28 day cycle)
            WorkoutEntry(date: Date(), cycleDay: 12, isPR: true),
            WorkoutEntry(date: Date(), cycleDay: 14, isPR: true),
            // PR outside
            WorkoutEntry(date: Date(), cycleDay: 22, isPR: true)
        ]
        
        viewModel.update(settings: settings, records: [], workouts: workouts, metrics: [])
        
        let prInsight = viewModel.personalInsights.first { $0.icon == "trophy.fill" }
        #expect(prInsight != nil)
    }
    
    @Test("Generates Weight insight when bloated in Luteal phase")
    @MainActor
    func generatesWeightInsight() {
        let viewModel = InsightsViewModel()
        let settings = CycleSettings()
        
        let metrics = [
            BodyMetric(date: Date(), isBloated: true, phaseRaw: CyclePhase.luteal.rawValue),
            BodyMetric(date: Date(), isBloated: true, phaseRaw: CyclePhase.luteal.rawValue)
        ]
        
        viewModel.update(settings: settings, records: [], workouts: [], metrics: metrics)
        
        let weightInsight = viewModel.personalInsights.first { $0.icon == "scalemass.fill" }
        #expect(weightInsight != nil)
        #expect(weightInsight?.importance == .high)
    }

    @Test("Surfaces a lightweight weight context summary when recent metrics exist")
    @MainActor
    func surfacesWeightContextSummary() {
        let viewModel = InsightsViewModel()
        let settings = CycleSettings()

        let latestMetric = BodyMetric(
            date: Date(),
            weight: 65.2,
            healthKitUUID: UUID().uuidString,
            sourceRaw: BodyMetricSource.appleHealth.rawValue,
            phaseRaw: CyclePhase.luteal.rawValue,
            cycleDay: 22
        )
        let previousMetric = BodyMetric(
            date: Date().addingTimeInterval(-5 * 24 * 3600),
            weight: 64.5,
            sourceRaw: BodyMetricSource.manual.rawValue,
            phaseRaw: CyclePhase.follicular.rawValue,
            cycleDay: 17
        )

        viewModel.update(settings: settings, records: [], workouts: [], metrics: [latestMetric, previousMetric])

        let summary = try? #require(viewModel.weightContextSummary)
        #expect(summary?.latestMetric.id == latestMetric.id)
        #expect(summary?.latestMetric.source == .appleHealth)
        #expect(summary?.retentionContext == .possibleLutealRetention)
    }

    @Test("Does not generate insights with insufficient data")
    @MainActor
    func noInsightsWithInsufficientData() {
        let viewModel = InsightsViewModel()
        let settings = CycleSettings()
        
        let workouts = [
            WorkoutEntry(date: Date(), cycleDay: 21, phaseRaw: CyclePhase.luteal.rawValue, rpe: 8)
        ]
        
        viewModel.update(settings: settings, records: [], workouts: workouts, metrics: [])
        
        #expect(viewModel.personalInsights.isEmpty)
    }
}
