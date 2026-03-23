import SwiftUI
import WidgetKit

private enum CycleWidgetPhase: String {
    case menstruation
    case follicular
    case ovulation
    case luteal

    init(storedValue: String?) {
        self = CycleWidgetPhase(rawValue: storedValue ?? "") ?? .follicular
    }

    var localizedName: String {
        switch self {
        case .menstruation:
            return String(localized: "phase.menstruation", defaultValue: "Menstruation")
        case .follicular:
            return String(localized: "phase.follicular", defaultValue: "Follikelphase")
        case .ovulation:
            return String(localized: "phase.ovulation", defaultValue: "Ovulation")
        case .luteal:
            return String(localized: "phase.luteal", defaultValue: "Lutealphase")
        }
    }

    var symbolName: String {
        switch self {
        case .menstruation:
            return "drop.fill"
        case .follicular:
            return "leaf.fill"
        case .ovulation:
            return "sun.max.fill"
        case .luteal:
            return "moon.stars.fill"
        }
    }

    var gradient: LinearGradient {
        LinearGradient(
            colors: gradientColors,
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    var supportingLine: String {
        switch self {
        case .menstruation:
            return String(
                localized: "widget.phase.supporting.menstruation",
                defaultValue: "Heute eher ruhig planen und Entlastung priorisieren."
            )
        case .follicular:
            return String(
                localized: "widget.phase.supporting.follicular",
                defaultValue: "Heute passt strukturierter Aufbau besser als Stillstand."
            )
        case .ovulation:
            return String(
                localized: "widget.phase.supporting.ovulation",
                defaultValue: "Heute ist dein klares Power-Fenster für Intensität."
            )
        case .luteal:
            return String(
                localized: "widget.phase.supporting.luteal",
                defaultValue: "Heute funktionieren Kontrolle und dosierter Fokus besser."
            )
        }
    }

    private var gradientColors: [Color] {
        switch self {
        case .menstruation:
            return [
                Color(red: 0.38, green: 0.06, blue: 0.13),
                Color(red: 0.84, green: 0.25, blue: 0.39),
            ]
        case .follicular:
            return [
                Color(red: 0.09, green: 0.28, blue: 0.25),
                Color(red: 0.24, green: 0.71, blue: 0.57),
            ]
        case .ovulation:
            return [
                Color(red: 0.46, green: 0.17, blue: 0.02),
                Color(red: 0.96, green: 0.57, blue: 0.16),
            ]
        case .luteal:
            return [
                Color(red: 0.19, green: 0.12, blue: 0.36),
                Color(red: 0.53, green: 0.38, blue: 0.84),
            ]
        }
    }
}

private struct CycleWidgetEntry: TimelineEntry {
    let date: Date
    let phase: CycleWidgetPhase
    let cycleDay: Int
    let trainingFocus: String
}

private enum CycleWidgetStore {
    static let suiteName = "group.Ken.CycleFlow"

    static func placeholder(date: Date = .now) -> CycleWidgetEntry {
        CycleWidgetEntry(
            date: date,
            phase: .follicular,
            cycleDay: 1,
            trainingFocus: String(
                localized: "today.decision.kind.moderate",
                defaultValue: "Moderat"
            )
        )
    }

    static func loadEntry(date: Date = .now) -> CycleWidgetEntry {
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            return placeholder(date: date)
        }

        let phase = CycleWidgetPhase(storedValue: defaults.string(forKey: "currentPhase"))
        let cycleDay = max(defaults.object(forKey: "cycleDay") as? Int ?? 1, 1)
        let storedFocus = defaults.string(forKey: "trainingFocus")?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let trainingFocus = if let storedFocus, storedFocus.isEmpty == false {
            storedFocus
        } else {
            String(localized: "today.decision.kind.moderate", defaultValue: "Moderat")
        }

        return CycleWidgetEntry(
            date: date,
            phase: phase,
            cycleDay: cycleDay,
            trainingFocus: trainingFocus
        )
    }
}

private struct CycleFocusWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> CycleWidgetEntry {
        CycleWidgetStore.placeholder()
    }

    func getSnapshot(in context: Context, completion: @escaping (CycleWidgetEntry) -> Void) {
        completion(CycleWidgetStore.loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CycleWidgetEntry>) -> Void) {
        let entry = CycleWidgetStore.loadEntry()
        let now = entry.date
        let calendar = Calendar.current
        let sixHoursFromNow = calendar.date(byAdding: .hour, value: 6, to: now) ?? now.addingTimeInterval(6 * 60 * 60)
        let nextDay = calendar.nextDate(
            after: now,
            matching: DateComponents(hour: 0, minute: 1),
            matchingPolicy: .nextTime
        ) ?? sixHoursFromNow
        let nextRefresh = min(sixHoursFromNow, nextDay)

        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

private struct CycleFocusWidgetEntryView: View {
    let entry: CycleWidgetEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        VStack {
            switch family {
            case .systemMedium:
                mediumBody
            default:
                smallBody
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(family == .systemMedium ? 18 : 16)
        .background(entry.phase.gradient)
        .foregroundStyle(.white)
    }

    private var smallBody: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Image(systemName: entry.phase.symbolName)
                    .font(.headline.weight(.bold))
                Spacer(minLength: 8)
                cycleDayBadge
            }

            Spacer(minLength: 0)

            Text(entry.phase.localizedName.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.white.opacity(0.78))

            Text(entry.trainingFocus)
                .font(.title3.weight(.bold))
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
    }

    private var mediumBody: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text(entry.phase.localizedName)
                        .font(.headline.weight(.semibold))
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    cycleDayBadge
                }

                Text(entry.trainingFocus)
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)

                Text(entry.phase.supportingLine)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.84))
                    .lineLimit(3)
            }

            Spacer(minLength: 0)

            ZStack {
                Circle()
                    .fill(.white.opacity(0.14))
                Image(systemName: entry.phase.symbolName)
                    .font(.system(size: 30, weight: .bold))
            }
            .frame(width: 72, height: 72)
        }
    }

    private var cycleDayBadge: some View {
        Text(
            String(
                localized: "widget.cycleDay",
                defaultValue: "Tag \(entry.cycleDay)"
            )
        )
        .font(.caption2.weight(.bold))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.white.opacity(0.16), in: Capsule())
    }
}

struct CycleFocusWidget: Widget {
    let kind: String = "CycleFocusWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CycleFocusWidgetProvider()) { entry in
            CycleFocusWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    Color.clear
                }
        }
        .configurationDisplayName("Cycle Focus")
        .description("Phase, Zyklustag und Trainingsfokus direkt auf dem Home Screen.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
