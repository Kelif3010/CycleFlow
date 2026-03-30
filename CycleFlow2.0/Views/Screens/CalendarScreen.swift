import SwiftUI
import SwiftData

struct CalendarScreen: View {
    let settings: CycleSettings
    let records: [CycleRecord]
    let entries: [CycleEntry]
    let healthKitManager: HealthKitManager
    let resetToTodayToken: Int

    @Query(sort: \WorkoutEntry.date, order: .reverse) private var workouts: [WorkoutEntry]

    private enum SelectedDaySheet: Identifiable {
        case edit(CalendarViewModel.CalendarDay)
        case summary(CalendarViewModel.CalendarDay)
        case preview(CalendarViewModel.CalendarDay)

        var id: Date {
            switch self {
            case .edit(let d), .summary(let d), .preview(let d): return d.date
            }
        }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var viewModel = CalendarViewModel()
    @State private var selectedDaySheet: SelectedDaySheet?
    @State private var showingDatePicker = false
    @State private var navigatingForward = true
    @AccessibilityFocusState private var focusedDay: Date?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 7)

    private var monthBinding: Binding<Int> {
        Binding(
            get: { Calendar.current.component(.month, from: viewModel.monthAnchor) },
            set: { newMonth in
                if let newDate = Calendar.current.date(bySetting: .month, value: newMonth, of: viewModel.monthAnchor) {
                    viewModel.monthAnchor = newDate
                }
            }
        )
    }

    private var yearBinding: Binding<Int> {
        Binding(
            get: { Calendar.current.component(.year, from: viewModel.monthAnchor) },
            set: { newYear in
                if let newDate = Calendar.current.date(bySetting: .year, value: newYear, of: viewModel.monthAnchor) {
                    viewModel.monthAnchor = newDate
                }
            }
        )
    }

    var body: some View {
        let calendarDays = viewModel.days(for: settings, records: records, entries: entries, workouts: workouts)

        NavigationStack {
            ZStack(alignment: .top) {
                AppDesign.Palette.screenBackground.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Centered Header with DatePicker Trigger + Prev/Next for VoiceOver
                    HStack(spacing: 0) {
                        Button {
                            changeMonth(by: -1)
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Vorheriger Monat")

                        Button(action: {
                            if reduceMotion {
                                showingDatePicker.toggle()
                            } else {
                                withAnimation(.spring(duration: 0.4)) {
                                    showingDatePicker.toggle()
                                }
                            }
                        }) {
                            HStack(spacing: 10) {
                                Text(viewModel.monthAnchor.formatted(.dateTime.month(.wide)))
                                Text(viewModel.monthAnchor.formatted(.dateTime.year()))

                                Image(systemName: "chevron.down.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(.secondary.opacity(showingDatePicker ? 1.0 : 0.5))
                                    .rotationEffect(.degrees(showingDatePicker ? 180 : 0))
                            }
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .padding(.vertical, 16)
                            .frame(maxWidth: .infinity)
                            .background(AppDesign.Palette.screenBackground)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Monat wählen: \(viewModel.monthAnchor.formatted(.dateTime.month(.wide))) \(viewModel.monthAnchor.formatted(.dateTime.year()))")
                        .accessibilityHint("Doppeltippen um Monats-Picker zu öffnen")

                        Button {
                            changeMonth(by: 1)
                        } label: {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .frame(width: 44, height: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Nächster Monat")
                    }
                    .zIndex(10)

                    // Main Content (No ScrollView)
                    VStack(alignment: .leading, spacing: 20) {
                        
                        // Main Calendar Block (Wider, less padding)
                        VStack(spacing: 12) {
                            // Weekday Symbols
                            HStack(spacing: 0) {
                                ForEach(viewModel.weekdaySymbols, id: \.self) { symbol in
                                    Text(symbol)
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundStyle(.secondary)
                                        .frame(maxWidth: .infinity)
                                }
                            }
                            .padding(.top, 4)

                            LazyVGrid(columns: columns, spacing: 8) {
                                ForEach(calendarDays) { day in
                                    CalendarDayCell(day: day, focusedDay: $focusedDay) {
                                        routeTap(day)
                                    }
                                }
                            }
                            .id(viewModel.monthAnchor)
                            .transition(.asymmetric(
                                insertion: .move(edge: navigatingForward ? .trailing : .leading),
                                removal: .move(edge: navigatingForward ? .leading : .trailing)
                            ))
                        }
                        .padding(12)
                        .glassStyle(cornerRadius: 32)

                        // Legend Area (Simplified, removed title)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 24) {
                                LegendItem(color: CyclePhase.menstruation.accentColor, icon: "drop.fill", label: String(localized: "calendar.legend.period"))
                                LegendItem(color: CyclePhase.ovulation.accentColor, icon: "sparkles", label: String(localized: "calendar.legend.ovulation"))
                                LegendItem(color: .primary.opacity(0.7), icon: "bolt.fill", label: "Power Window")
                            }
                            .padding(.horizontal, 8)
                        }
                        .padding(.top, 4)
                        
                        Spacer()
                    }
                    .padding(.horizontal, 12) // Near full width
                    .padding(.top, 8)
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 30)
                        .onEnded { value in
                            if !showingDatePicker {
                                if value.translation.width < -60 {
                                    changeMonth(by: 1)
                                } else if value.translation.width > 60 {
                                    changeMonth(by: -1)
                                }
                            }
                        }
                )
                .accessibilityElement(children: .contain)
                .accessibilityAction(named: String(localized: "calendar.prevMonth", defaultValue: "Vorheriger Monat")) {
                    changeMonth(by: -1)
                }
                .accessibilityAction(named: String(localized: "calendar.nextMonth", defaultValue: "Nächster Monat")) {
                    changeMonth(by: 1)
                }

                // Top Picker Overlay
                if showingDatePicker {
                    ZStack(alignment: .top) {
                        // Dimmed Background
                        Color.black.opacity(0.15)
                            .ignoresSafeArea()
                            .onTapGesture {
                                if reduceMotion {
                                    showingDatePicker = false
                                } else {
                                    withAnimation(.spring(duration: 0.4)) {
                                        showingDatePicker = false
                                    }
                                }
                            }
                        
                        // Compact Picker Container
                        VStack(spacing: 0) {
                            HStack(spacing: 0) {
                                Picker("Monat", selection: monthBinding) {
                                    ForEach(1...12, id: \.self) { month in
                                        Text(Calendar.current.monthSymbols[month - 1].capitalized)
                                            .tag(month)
                                    }
                                }
                                .pickerStyle(.wheel)
                                .frame(maxWidth: .infinity)
                                
                                Picker("Jahr", selection: yearBinding) {
                                    ForEach(2020...2035, id: \.self) { year in
                                        Text(String(format: "%d", year))
                                            .tag(year)
                                    }
                                }
                                .pickerStyle(.wheel)
                                .frame(maxWidth: .infinity)
                            }
                            .frame(height: 180)
                            .padding(.horizontal)
                            .background(
                                RoundedRectangle(cornerRadius: 32, style: .continuous)
                                    .fill(.ultraThinMaterial)
                                    .shadow(color: .black.opacity(0.1), radius: 20, x: 0, y: 10)
                            )
                            .padding(.horizontal, 12)
                            .padding(.top, 70) // Below header
                        }
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    .zIndex(5)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .sheet(item: $selectedDaySheet) { sheet in
            switch sheet {
            case .edit(let day):
                let focusedDayID = day.id
                DayDetailSheet(
                    day: day,
                    existingEntry: entry(for: day),
                    settings: settings,
                    healthKitManager: healthKitManager
                )
                .onDisappear {
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(100))
                        focusedDay = focusedDayID
                    }
                }
            case .summary(let day):
                DaySummarySheet(day: day, settings: settings, healthKitManager: healthKitManager)
            case .preview(let day):
                PhasePreviewSheet(day: day, settings: settings)
            }
        }
        .onChange(of: resetToTodayToken) { _, _ in
            PredictionDebug.counter("CalendarScreen.resetToToday")
            if reduceMotion {
                viewModel.jumpToToday()
            } else {
                withAnimation(.spring(duration: 0.4)) {
                    viewModel.jumpToToday()
                }
            }
        }
        .onAppear {
            PredictionDebug.counter("CalendarScreen.appear")
        }
        .predictionDebugRenderProbe("CalendarScreen")
    }

    private func routeTap(_ day: CalendarViewModel.CalendarDay) {
        let today = Calendar.current.startOfDay(for: Date())
        let dayStart = Calendar.current.startOfDay(for: day.date)
        if dayStart < today {
            selectedDaySheet = .summary(day)
        } else if dayStart > today {
            selectedDaySheet = .preview(day)
        } else {
            selectedDaySheet = .edit(day)
        }
    }

    private func changeMonth(by value: Int) {
        navigatingForward = value > 0
        let action = {
            if value > 0 {
                viewModel.goToNextMonth()
            } else {
                viewModel.goToPreviousMonth()
            }
        }
        if reduceMotion {
            action()
        } else {
            withAnimation(.spring(duration: 0.4)) { action() }
        }
    }

    private func entry(for day: CalendarViewModel.CalendarDay) -> CycleEntry? {
        let calendar = Calendar.current
        let targetDate = calendar.startOfDay(for: day.date)
        return entries.first { calendar.isDate($0.date, inSameDayAs: targetDate) }
    }
}

private struct LegendItem: View {
    let color: Color
    let icon: String?
    let label: String

    var body: some View {
        HStack(spacing: 8) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(color)
            } else {
                Circle()
                    .fill(color)
                    .frame(width: 10, height: 10)
            }
            
            Text(label)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
        }
    }
}
