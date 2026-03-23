import Foundation
import OSLog

#if DEBUG
import SwiftUI
import UIKit
#if canImport(MetricKit)
import MetricKit
internal import Combine
#endif
#endif

enum PredictionLog {
    static let subsystem = Bundle.main.bundleIdentifier ?? "Ken.CycleFlow2"

    static let prediction = Logger(subsystem: subsystem, category: "Prediction")
    static let performance = Logger(subsystem: subsystem, category: "PredictionPerformance")
    static let lifecycle = Logger(subsystem: subsystem, category: "Lifecycle")
    static let health = Logger(subsystem: subsystem, category: "HealthKit")
    static let notifications = Logger(subsystem: subsystem, category: "Notifications")
}

enum PredictionDebug {
    static func event(
        _ name: String,
        metadata: [String: String] = [:],
        logger: Logger = PredictionLog.prediction,
        level: PredictionDebugLevel = .debug
    ) {
        #if DEBUG
        let message = render(name: name, metadata: metadata)
        write(message, to: logger, level: level)
        PredictionDebugStore.shared.recordEvent(
            PredictionDebugEvent(
                name: name,
                message: message,
                metadata: metadata
            )
        )
        #endif
    }

    static func snapshot(
        source: String,
        settings: CycleSettings,
        records: [CycleRecord],
        referenceDate: Date = .now,
        logger: Logger = PredictionLog.prediction
    ) {
        #if DEBUG
        let snapshot = PredictionDebugSnapshot.capture(
            source: source,
            settings: settings,
            records: records,
            referenceDate: referenceDate
        )
        logger.debug("\(snapshot.logLine, privacy: .public)")
        PredictionDebugStore.shared.recordSnapshot(snapshot)
        #endif
    }

    @discardableResult
    static func measure<T>(
        _ name: String,
        metadata: [String: String] = [:],
        logger: Logger = PredictionLog.performance,
        slowThresholdMilliseconds: Double = 8,
        _ work: () -> T
    ) -> T {
        #if DEBUG
        let start = CFAbsoluteTimeGetCurrent()
        let result = work()
        let durationMilliseconds = (CFAbsoluteTimeGetCurrent() - start) * 1_000
        PredictionDebugStore.shared.recordCounter(
            name: name,
            durationMilliseconds: durationMilliseconds
        )
        if durationMilliseconds >= slowThresholdMilliseconds {
            let slowMessage = render(
                name: "slow.\(name)",
                metadata: metadata.merging([
                    "durationMs": format(durationMilliseconds)
                ]) { _, new in new }
            )
            logger.notice("\(slowMessage, privacy: .public)")
        }
        return result
        #else
        return work()
        #endif
    }

    @discardableResult
    static func measure<T>(
        _ name: String,
        metadata: [String: String] = [:],
        logger: Logger = PredictionLog.performance,
        slowThresholdMilliseconds: Double = 8,
        _ work: () async -> T
    ) async -> T {
        #if DEBUG
        let start = CFAbsoluteTimeGetCurrent()
        let result = await work()
        let durationMilliseconds = (CFAbsoluteTimeGetCurrent() - start) * 1_000
        PredictionDebugStore.shared.recordCounter(
            name: name,
            durationMilliseconds: durationMilliseconds
        )
        if durationMilliseconds >= slowThresholdMilliseconds {
            let slowMessage = render(
                name: "slow.\(name)",
                metadata: metadata.merging([
                    "durationMs": format(durationMilliseconds)
                ]) { _, new in new }
            )
            logger.notice("\(slowMessage, privacy: .public)")
        }
        return result
        #else
        return await work()
        #endif
    }

    static func counter(_ name: String) {
        #if DEBUG
        PredictionDebugStore.shared.recordCounter(name: name)
        #endif
    }

    static func render(name: String, metadata: [String: String]) -> String {
        guard metadata.isEmpty == false else {
            return name
        }

        let payload = metadata
            .keys
            .sorted()
            .map { key in
                "\(key)=\(metadata[key] ?? "")"
            }
            .joined(separator: " ")

        return "\(name) \(payload)"
    }

    static func format(_ value: Double) -> String {
        String(format: "%.1f", locale: Locale(identifier: "en_US_POSIX"), value)
    }

    private static func write(
        _ message: String,
        to logger: Logger,
        level: PredictionDebugLevel
    ) {
        #if DEBUG
        switch level {
        case .debug:
            logger.debug("\(message, privacy: .public)")
        case .info:
            logger.info("\(message, privacy: .public)")
        case .notice:
            logger.notice("\(message, privacy: .public)")
        case .error:
            logger.error("\(message, privacy: .public)")
        }
        #endif
    }
}

enum PredictionDebugLevel {
    case debug
    case info
    case notice
    case error
}

#if DEBUG
struct PredictionDebugEvent: Identifiable {
    let id = UUID()
    let timestamp: Date
    let name: String
    let message: String
    let metadata: [String: String]

    init(
        timestamp: Date = .now,
        name: String,
        message: String,
        metadata: [String: String]
    ) {
        self.timestamp = timestamp
        self.name = name
        self.message = message
        self.metadata = metadata
    }
}

struct PredictionDebugSnapshot: Identifiable {
    let id = UUID()
    let timestamp: Date
    let source: String
    let anchorDate: Date
    let recentCycleLengths: [Int]
    let recentPeriodDurations: [Int]
    let recentRecordSummaries: [String]
    let effectiveCycleLength: Int
    let effectivePeriodDuration: Int
    let confidence: String
    let currentCycleDay: Int
    let currentPhase: String
    let nextPeriodWindow: String
    let nextOvulationWindow: String
    let nextPowerWindow: String

    static func capture(
        source: String,
        settings: CycleSettings,
        records: [CycleRecord],
        referenceDate: Date
    ) -> Self {
        let calculator = CycleCalculator()
        let normalizedReferenceDate = Calendar.current.startOfDay(for: referenceDate)
        let observedRecords = records.filter { $0.isSeed == false }
        let recordsUsed = observedRecords.isEmpty ? records : observedRecords
        let recentCycleLengths = Array(recordsUsed.compactMap(\.calculatedLength).suffix(6))
        let recentPeriodDurations = Array(recordsUsed.map(\.periodDuration).suffix(6))
        let recentRecordSummaries = Array(recordsUsed.suffix(6)).map {
            [
                $0.startDate.formatted(.dateTime.year().month().day()),
                "src:\($0.source)",
                "len:\($0.calculatedLength.map(String.init) ?? "-")",
                "dur:\($0.periodDuration)",
            ].joined(separator: " ")
        }

        let effectiveCycleLength = calculator.effectiveCycleLength(settings: settings, records: records)
        let effectivePeriodDuration = calculator.effectivePeriodDuration(settings: settings, records: records)
        let forecastDay = calculator.forecast(
            settings: settings,
            records: records,
            startDate: normalizedReferenceDate,
            days: 1
        ).first
        let currentCycleDay = forecastDay?.cycleDay
            ?? calculator.cycleDay(
                from: settings.lastPeriodStartDate,
                cycleLength: effectiveCycleLength,
                referenceDate: normalizedReferenceDate
            )
        let currentPhase = forecastDay?.phase
            ?? calculator.phase(
                cycleDay: currentCycleDay,
                periodDuration: effectivePeriodDuration,
                cycleLength: effectiveCycleLength
            )
        let nextPeriodWindow = calculator.nextPeriodWindow(
            settings: settings,
            records: records,
            referenceDate: normalizedReferenceDate
        )
        let nextOvulationWindow = calculator.nextOvulationWindow(
            settings: settings,
            records: records,
            referenceDate: normalizedReferenceDate
        )

        return PredictionDebugSnapshot(
            timestamp: .now,
            source: source,
            anchorDate: Calendar.current.startOfDay(for: settings.lastPeriodStartDate),
            recentCycleLengths: recentCycleLengths,
            recentPeriodDurations: recentPeriodDurations,
            recentRecordSummaries: recentRecordSummaries,
            effectiveCycleLength: effectiveCycleLength,
            effectivePeriodDuration: effectivePeriodDuration,
            confidence: calculator.confidence(from: records).rawValue,
            currentCycleDay: currentCycleDay,
            currentPhase: currentPhase.rawValue,
            nextPeriodWindow: windowDescription(nextPeriodWindow),
            nextOvulationWindow: windowDescription(nextOvulationWindow),
            nextPowerWindow: powerWindowDescription(nextOvulationWindow)
        )
    }

    var logLine: String {
        PredictionDebug.render(
            name: "prediction_snapshot",
            metadata: [
                "source": source,
                "anchor": anchorDate.formatted(.dateTime.year().month().day()),
                "cycleLengths": recentCycleLengths.map(String.init).joined(separator: ","),
                "periodDurations": recentPeriodDurations.map(String.init).joined(separator: ","),
                "effectiveCycleLength": "\(effectiveCycleLength)",
                "effectivePeriodDuration": "\(effectivePeriodDuration)",
                "confidence": confidence,
                "cycleDay": "\(currentCycleDay)",
                "phase": currentPhase,
                "nextPeriodWindow": nextPeriodWindow,
                "nextOvulationWindow": nextOvulationWindow,
                "nextPowerWindow": nextPowerWindow,
            ]
        )
    }

    private static func windowDescription(_ window: CycleCalculator.PredictionWindow?) -> String {
        guard let window else {
            return "-"
        }

        let center = window.centerDate.formatted(.dateTime.year().month().day())
        let earliest = window.earliestDate.formatted(.dateTime.year().month().day())
        let latest = window.latestDate.formatted(.dateTime.year().month().day())

        return "\(earliest)→\(latest) center:\(center) conf:\(window.confidence.rawValue)"
    }

    private static func powerWindowDescription(_ ovulationWindow: CycleCalculator.PredictionWindow?) -> String {
        guard let ovulationWindow else {
            return "-"
        }

        let calendar = Calendar.current
        let start = calendar.date(byAdding: .day, value: -4, to: ovulationWindow.centerDate) ?? ovulationWindow.centerDate
        let end = calendar.date(byAdding: .day, value: -1, to: ovulationWindow.centerDate) ?? ovulationWindow.centerDate

        return "\(start.formatted(.dateTime.year().month().day()))→\(end.formatted(.dateTime.year().month().day()))"
    }
}

struct PredictionDebugCounter: Identifiable {
    var id: String { name }
    let name: String
    var count: Int
    var lastTimestamp: Date
    var lastDurationMilliseconds: Double?
    var maxDurationMilliseconds: Double?
}

struct PredictionDebugStoreState {
    let events: [PredictionDebugEvent]
    let snapshots: [PredictionDebugSnapshot]
    let counters: [PredictionDebugCounter]
}

final class PredictionDebugStore {
    static let shared = PredictionDebugStore()

    private let lock = NSLock()
    private var events: [PredictionDebugEvent] = []
    private var snapshots: [PredictionDebugSnapshot] = []
    private var counters: [String: PredictionDebugCounter] = [:]

    private init() {}

    func recordEvent(_ event: PredictionDebugEvent) {
        lock.withLock {
            events.insert(event, at: 0)
            if events.count > 100 {
                events.removeLast(events.count - 100)
            }
        }
    }

    func recordSnapshot(_ snapshot: PredictionDebugSnapshot) {
        lock.withLock {
            snapshots.insert(snapshot, at: 0)
            if snapshots.count > 32 {
                snapshots.removeLast(snapshots.count - 32)
            }
        }
    }

    func recordCounter(name: String, durationMilliseconds: Double? = nil) {
        lock.withLock {
            var counter = counters[name] ?? PredictionDebugCounter(
                name: name,
                count: 0,
                lastTimestamp: .now,
                lastDurationMilliseconds: nil,
                maxDurationMilliseconds: nil
            )
            counter.count += 1
            counter.lastTimestamp = .now
            counter.lastDurationMilliseconds = durationMilliseconds
            if let durationMilliseconds {
                counter.maxDurationMilliseconds = max(counter.maxDurationMilliseconds ?? 0, durationMilliseconds)
            }
            counters[name] = counter
        }
    }

    func snapshotState() -> PredictionDebugStoreState {
        lock.withLock {
            PredictionDebugStoreState(
                events: events,
                snapshots: snapshots,
                counters: counters.values.sorted { lhs, rhs in
                    if lhs.count != rhs.count {
                        return lhs.count > rhs.count
                    }
                    return lhs.name < rhs.name
                }
            )
        }
    }

    func clear() {
        lock.withLock {
            events.removeAll()
            snapshots.removeAll()
            counters.removeAll()
        }
    }
}

private extension NSLock {
    func withLock<T>(_ body: () -> T) -> T {
        lock()
        defer { unlock() }
        return body()
    }
}

struct PredictionDebugRenderProbe: UIViewRepresentable {
    let name: String

    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        view.isUserInteractionEnabled = false
        view.isHidden = true
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        PredictionDebugStore.shared.recordCounter(name: "\(name).render")
    }
}

extension View {
    @ViewBuilder
    func predictionDebugRenderProbe(_ name: String) -> some View {
        background(
            PredictionDebugRenderProbe(name: name)
                .frame(width: 0, height: 0)
                .allowsHitTesting(false)
        )
    }
}

struct PredictionDebugLauncherButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "ladybug.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(.white)
                .padding(16)
                .background(.black.opacity(0.78), in: Circle())
        }
        .buttonStyle(.plain)
        .shadow(color: .black.opacity(0.25), radius: 12, x: 0, y: 6)
        .padding(.trailing, 18)
        .padding(.bottom, 22)
        .accessibilityLabel("Prediction Debug")
    }
}

struct PredictionDebugPanelView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var state = PredictionDebugStore.shared.snapshotState()
    private let timer = Timer.publish(every: 0.75, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            List {
                Section("Counters") {
                    if state.counters.isEmpty {
                        Text("Noch keine Counter")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(state.counters) { counter in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(counter.name)
                                    .font(.system(.body, design: .monospaced))
                                Text("count \(counter.count) • last \(counter.lastTimestamp.formatted(date: .omitted, time: .standard))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)

                                if let lastDurationMilliseconds = counter.lastDurationMilliseconds {
                                    Text("last \(PredictionDebug.format(lastDurationMilliseconds)) ms • max \(PredictionDebug.format(counter.maxDurationMilliseconds ?? lastDurationMilliseconds)) ms")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                Section("Snapshots") {
                    if state.snapshots.isEmpty {
                        Text("Noch keine Snapshots")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(state.snapshots) { snapshot in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(snapshot.source)
                                    .font(.headline)
                                Text(snapshot.timestamp.formatted(date: .omitted, time: .standard))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                debugRow("Anchor", snapshot.anchorDate.formatted(.dateTime.year().month().day()))
                                debugRow("Cycle Lengths", snapshot.recentCycleLengths.map(String.init).joined(separator: ", "))
                                debugRow("Period Durations", snapshot.recentPeriodDurations.map(String.init).joined(separator: ", "))
                                debugRow("Effective", "\(snapshot.effectiveCycleLength) / \(snapshot.effectivePeriodDuration)")
                                debugRow("Confidence", snapshot.confidence)
                                debugRow("Heute", "\(snapshot.currentPhase) • Tag \(snapshot.currentCycleDay)")
                                debugRow("Next Period", snapshot.nextPeriodWindow)
                                debugRow("Next Ovulation", snapshot.nextOvulationWindow)
                                debugRow("Next Power", snapshot.nextPowerWindow)

                                if snapshot.recentRecordSummaries.isEmpty == false {
                                    Text(snapshot.recentRecordSummaries.joined(separator: "\n"))
                                        .font(.system(.caption2, design: .monospaced))
                                        .foregroundStyle(.secondary)
                                        .padding(.top, 2)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }

                Section("Events") {
                    if state.events.isEmpty {
                        Text("Noch keine Events")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(state.events) { event in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(event.name)
                                    .font(.headline)
                                Text(event.timestamp.formatted(date: .omitted, time: .standard))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(event.message)
                                    .font(.system(.caption, design: .monospaced))
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                Section("Analytics Events") {
                    NavigationLink("Events anzeigen") {
                        AnalyticsDebugView()
                    }
                }
            }
            .navigationTitle("Prediction Debug")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Schließen") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Leeren") {
                        PredictionDebugStore.shared.clear()
                        refresh()
                    }
                }
            }
            .onAppear(perform: refresh)
            .onReceive(timer) { _ in
                refresh()
            }
        }
    }

    private func refresh() {
        state = PredictionDebugStore.shared.snapshotState()
    }

    private func debugRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text(title)
                .font(.caption.weight(.semibold))
                .frame(width: 96, alignment: .leading)
            Text(value.isEmpty ? "-" : value)
                .font(.system(.caption, design: .monospaced))
                .foregroundStyle(.secondary)
        }
    }
}

#if canImport(MetricKit)
final class DebugMetricKitSubscriber: NSObject, MXMetricManagerSubscriber {
    static let shared = DebugMetricKitSubscriber()
    private var isSubscribed = false

    func subscribeIfNeeded() {
        guard isSubscribed == false else {
            return
        }

        MXMetricManager.shared.add(self)
        isSubscribed = true
        PredictionDebug.event(
            "metrickit.subscribed",
            metadata: [:],
            logger: PredictionLog.performance,
            level: .info
        )
    }

    func didReceive(_ payloads: [MXMetricPayload]) {
        PredictionDebug.event(
            "metrickit.metrics",
            metadata: ["count": "\(payloads.count)"],
            logger: PredictionLog.performance,
            level: .info
        )
    }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        PredictionDebug.event(
            "metrickit.diagnostics",
            metadata: ["count": "\(payloads.count)"],
            logger: PredictionLog.performance,
            level: .notice
        )
    }
}
#endif
#else
extension View {
    @ViewBuilder
    func predictionDebugRenderProbe(_ name: String) -> some View {
        self
    }
}
#endif
