import SwiftUI

struct CalendarScreen: View {
    let settings: CycleSettings
    let records: [CycleRecord]
    let entries: [CycleEntry]
    let healthKitManager: HealthKitManager
    let resetToTodayToken: Int

    @State private var viewModel = CalendarViewModel()
    @State private var selectedDay: CalendarViewModel.CalendarDay?
    @AccessibilityFocusState private var focusedDay: Date?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 7)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Button(action: viewModel.goToPreviousMonth) {
                            Image(systemName: "chevron.left")
                                .font(.headline.weight(.bold))
                                .frame(width: 42, height: 42)
                                .background(.thinMaterial, in: Circle())
                        }
                        .accessibilityLabel(String(localized: "calendar.previousMonth"))

                        Spacer()

                        Text(viewModel.monthTitle.capitalized)
                            .font(.title2.weight(.bold))

                        Spacer()

                        Button(action: viewModel.goToNextMonth) {
                            Image(systemName: "chevron.right")
                                .font(.headline.weight(.bold))
                                .frame(width: 42, height: 42)
                                .background(.thinMaterial, in: Circle())
                        }
                        .accessibilityLabel(String(localized: "calendar.nextMonth"))
                    }

                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(viewModel.weekdaySymbols, id: \.self) { symbol in
                            Text(symbol)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                        }

                        ForEach(viewModel.days(for: settings, records: records, entries: entries)) { day in
                            CalendarDayCell(day: day, focusedDay: $focusedDay) {
                                selectedDay = day
                            }
                        }
                    }

                    HStack(spacing: 18) {
                        LegendItem(color: CyclePhase.menstruation.accentColor, label: String(localized: "calendar.legend.period"))
                        LegendItem(color: CyclePhase.ovulation.accentColor, label: String(localized: "calendar.legend.ovulation"))
                    }
                    .padding(.top, 6)
                }
                .padding(20)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 24)
                    .onEnded { value in
                        if value.translation.width < -60 {
                            viewModel.goToNextMonth()
                        } else if value.translation.width > 60 {
                            viewModel.goToPreviousMonth()
                        }
                    }
            )
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(item: $selectedDay) { day in
            DayDetailSheet(
                day: day,
                existingEntry: entry(for: day),
                settings: settings,
                allEntries: entries,
                healthKitManager: healthKitManager
            )
                .onDisappear {
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(100))
                        focusedDay = day.id
                    }
                }
        }
        .onChange(of: resetToTodayToken) { _ in
            viewModel.jumpToToday()
        }
    }

    private func entry(for day: CalendarViewModel.CalendarDay) -> CycleEntry? {
        let calendar = Calendar.current
        let targetDate = calendar.startOfDay(for: day.date)
        return entries.first { calendar.isDate($0.date, inSameDayAs: targetDate) }
    }
}

private struct CalendarDayCell: View {
    let day: CalendarViewModel.CalendarDay
    let focusedDay: AccessibilityFocusState<Date?>.Binding
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text("\(day.dayNumber)")
                    .font(.body.weight(day.isToday ? .bold : .medium))

                HStack(spacing: 4) {
                    if day.isPredictedPeriodStart {
                        Circle()
                            .fill(CyclePhase.menstruation.accentColor)
                            .frame(width: 6, height: 6)
                    }
                    if day.isPredictedOvulation {
                        Circle()
                            .fill(CyclePhase.ovulation.accentColor)
                            .frame(width: 6, height: 6)
                    }
                }
                .frame(height: 8)
            }
            .foregroundStyle(day.isCurrentMonth ? Color.primary : Color.secondary.opacity(0.4))
            .frame(maxWidth: .infinity, minHeight: 58)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(backgroundColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(day.isToday ? Color.white.opacity(0.95) : .clear, lineWidth: 3)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .inset(by: 3)
                            .stroke(day.isToday ? day.phase.accentColor : .clear, lineWidth: 2)
                    )
            )
            .shadow(color: day.isToday ? day.phase.accentColor.opacity(0.25) : .clear, radius: 6)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(day.date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
        .accessibilityValue(accessibilityValue)
        .accessibilityHint(String(localized: "calendar.openDay"))
        .accessibilityFocused(focusedDay, equals: day.id)
    }

    private var accessibilityValue: String {
        var segments = [
            day.phase.localizedName,
            String(format: String(localized: "calendar.detail.cycleDay"), locale: .current, day.cycleDay)
        ]

        if day.isToday {
            segments.append(String(localized: "calendar.today"))
        }

        if day.isPredictedPeriodStart {
            segments.append(String(localized: "calendar.legend.period"))
        }

        if day.isPredictedOvulation {
            segments.append(String(localized: "calendar.legend.ovulation"))
        }

        return segments.joined(separator: ", ")
    }

    private var backgroundColor: Color {
        if day.hasTrackedFlow {
            return Color(red: 0.78, green: 0.30, blue: 0.38).opacity(day.isCurrentMonth ? 0.96 : 0.45)
        }

        return day.phase.secondaryColor.opacity(day.isCurrentMonth ? 0.9 : 0.35)
    }
}

private struct LegendItem: View {
    let color: Color
    let label: String

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
    }
}
