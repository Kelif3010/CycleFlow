import Foundation
import MetricKit
import os.log

#if DEBUG
import SwiftUI
#endif

// MARK: - Production Logger

private let analyticsLogger = Logger(subsystem: "Ken.CycleFlow", category: "Analytics")

// MARK: - MetricKit Observer (production)

#if canImport(MetricKit)
private final class MetricKitObserver: NSObject, MXMetricManagerSubscriber {
    nonisolated func didReceive(_ payloads: [MXMetricPayload]) {
        let logger = Logger(subsystem: "Ken.CycleFlow", category: "Analytics")
        logger.info("metrickit: \(payloads.count) metric payload(s)")
    }

    nonisolated func didReceive(_ payloads: [MXDiagnosticPayload]) {
        let logger = Logger(subsystem: "Ken.CycleFlow", category: "Analytics")
        let crashes = payloads.reduce(0) { $0 + ($1.crashDiagnostics?.count ?? 0) }
        logger.error("metrickit: \(payloads.count) diagnostic payload(s), crashes=\(crashes)")
    }
}
#endif

// MARK: - Analytics Service

/// Local-only, DSGVO-compliant analytics service.
/// Persists events to the shared App Group UserDefaults (no network, no PII).
@MainActor
@Observable
final class AnalyticsService {
    static let shared = AnalyticsService()

    // MARK: - Storage Keys
    private let suiteName = "group.Ken.CycleFlow"
    private let eventsKey = "analytics_events_v1"
    private let firstOpenKey = "analytics_first_open_date"
    private let lastDailyOpenKey = "analytics_last_daily_open"
    private let hasLoggedPeriodKey = "analytics_has_logged_period"
    private let hasLoggedWorkoutKey = "analytics_has_logged_workout"
    private let maxStoredEvents = 100

    // MARK: - Debug State

    #if DEBUG
    private(set) var recentEvents: [(name: String, timestamp: Date, properties: [String: String])] = []
    private let maxDebugEvents = 50
    #endif

    // MARK: - MetricKit

    #if canImport(MetricKit)
    private let metricKitObserver = MetricKitObserver()
    #endif

    // MARK: - Init

    private init() {
        #if canImport(MetricKit)
        MXMetricManager.shared.add(metricKitObserver)
        #endif
    }

    // MARK: - Core Tracking

    func track(_ name: String, properties: [String: String] = [:]) {
        analyticsLogger.info("analytics: \(name, privacy: .public) \(properties.description, privacy: .public)")
        persist(name: name, properties: properties)
        #if DEBUG
        recentEvents.append((name: name, timestamp: .now, properties: properties))
        if recentEvents.count > maxDebugEvents {
            recentEvents.removeFirst()
        }
        #endif
    }

    // MARK: - North-Star Events

    /// Activation — fires once when onboarding completes.
    func trackOnboardingCompleted() {
        track("onboarding_completed")
    }

    /// Activation — fires only on the first period log ever.
    func trackFirstPeriodLogged() {
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }
        guard defaults.bool(forKey: hasLoggedPeriodKey) == false else { return }
        defaults.set(true, forKey: hasLoggedPeriodKey)
        track("first_period_logged")
    }

    /// Activation — fires only on the first workout log ever.
    func trackFirstWorkoutLogged() {
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }
        guard defaults.bool(forKey: hasLoggedWorkoutKey) == false else { return }
        defaults.set(true, forKey: hasLoggedWorkoutKey)
        track("first_workout_logged")
    }

    /// Retention — fires once per calendar day on first app open of that day.
    func trackAppOpened() {
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }
        let now = Date()

        // Record first-open date for retention day calculation
        if defaults.object(forKey: firstOpenKey) == nil {
            defaults.set(now, forKey: firstOpenKey)
        }
        let firstOpen = (defaults.object(forKey: firstOpenKey) as? Date) ?? now
        let dayN = Calendar.current.dateComponents([.day], from: firstOpen, to: now).day ?? 0

        // Only fire once per calendar day
        let lastDailyOpen = defaults.object(forKey: lastDailyOpenKey) as? Date
        let alreadyCountedToday = lastDailyOpen.map {
            Calendar.current.isDate($0, inSameDayAs: now)
        } ?? false
        guard !alreadyCountedToday else { return }

        defaults.set(now, forKey: lastDailyOpenKey)
        track("app_opened_day_N", properties: ["day_n": "\(dayN)"])
    }

    /// Feature discovery — fires on each Today tab visit.
    func trackTodayOpened() {
        track("today_opened")
    }

    /// Feature discovery — fires on each Insights tab visit.
    func trackInsightsOpened() {
        track("insights_opened")
    }

    // MARK: - Persistence

    private func persist(name: String, properties: [String: String]) {
        guard let defaults = UserDefaults(suiteName: suiteName) else { return }
        var entry: [String: String] = [
            "name": name,
            "ts": ISO8601DateFormatter().string(from: .now),
        ]
        for (key, value) in properties { entry[key] = value }

        var stored = (defaults.object(forKey: eventsKey) as? [[String: String]]) ?? []
        stored.append(entry)
        if stored.count > maxStoredEvents {
            stored = Array(stored.suffix(maxStoredEvents))
        }
        defaults.set(stored, forKey: eventsKey)
    }
}

// MARK: - Debug View

#if DEBUG
struct AnalyticsDebugView: View {
    private var service: AnalyticsService { AnalyticsService.shared }

    var body: some View {
        NavigationStack {
            List {
                if service.recentEvents.isEmpty {
                    Text("No events fired yet in this session.")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                } else {
                    ForEach(service.recentEvents.reversed(), id: \.timestamp) { event in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(event.name)
                                .font(.system(.caption, design: .monospaced).weight(.semibold))
                            if !event.properties.isEmpty {
                                Text(event.properties.map { "\($0.key): \($0.value)" }
                                    .joined(separator: ", "))
                                    .font(.system(.caption2, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                            Text(event.timestamp, style: .time)
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .navigationTitle("Analytics Events")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
#endif
