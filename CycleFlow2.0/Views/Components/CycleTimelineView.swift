import SwiftUI

struct CycleTimelineView: View {
    let cycleDay: Int
    let cycleLength: Int
    let periodDuration: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var selectedDay: Int?
    @State private var isVisible = false
    
    private let calculator = CycleCalculator()
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header with Selected Day Info
            HStack(alignment: .firstTextBaseline) {
                Text(String(localized: "today.timeline.title"))
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(1.0)
                
                Spacer()
                
                if let day = selectedDay ?? (isVisible ? cycleDay : nil) {
                    let phase = calculator.phase(cycleDay: day, periodDuration: periodDuration, cycleLength: cycleLength)
                    Text("\(phase.localizedName) • \(String(format: String(localized: "calendar.detail.cycleDay"), locale: .current, day))")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(phase.accentColor)
                        .transition(.opacity.combined(with: .move(edge: .trailing)))
                }
            }
            .padding(.horizontal, 4)
            
            // Timeline Segments
            ScrollViewReader { scrollProxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(1...cycleLength, id: \.self) { day in
                            Button {
                                if reduceMotion {
                                    selectedDay = day
                                } else {
                                    withAnimation(.spring(duration: 0.3)) {
                                        selectedDay = day
                                    }
                                }
                            } label: {
                                TimelineSegment(
                                    day: day,
                                    isToday: day == cycleDay,
                                    isSelected: day == selectedDay,
                                    phase: calculator.phase(cycleDay: day, periodDuration: periodDuration, cycleLength: cycleLength),
                                    isPowerWindow: calculator.isPowerWindow(cycleDay: day, cycleLength: cycleLength)
                                )
                                .contentShape(Rectangle())
                            }
                            .id(day)
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text("Tag \(day) auswählen"))
                        }
                    }
                    .padding(.vertical, 8)
                    .padding(.horizontal, 4)
                }
                .task(id: cycleDay) {
                    // Kurzes Delay damit der ScrollView-Inhalt gerendert ist
                    try? await Task.sleep(for: .milliseconds(50))
                    if reduceMotion {
                        scrollProxy.scrollTo(cycleDay, anchor: .center)
                    } else {
                        withAnimation(.spring(duration: 0.4)) {
                            scrollProxy.scrollTo(cycleDay, anchor: .center)
                        }
                    }
                    isVisible = true
                }
            }
            
            // Detail Card (Only visible when a day is selected or by default for today)
            let day = selectedDay ?? cycleDay
            if selectedDay != nil || day == cycleDay {
                TimelineDetailView(
                    day: day,
                    phase: calculator.phase(cycleDay: day, periodDuration: periodDuration, cycleLength: cycleLength),
                    isPowerWindow: calculator.isPowerWindow(cycleDay: day, cycleLength: cycleLength),
                    isToday: day == cycleDay
                )
                .transition(.asymmetric(insertion: .push(from: .bottom).combined(with: .opacity), removal: .opacity))
            }
        }
        .padding(20)
        .glassStyle(cornerRadius: 32)
    }
}

private struct TimelineSegment: View {
    let day: Int
    let isToday: Bool
    let isSelected: Bool
    let phase: CyclePhase
    let isPowerWindow: Bool
    
    var body: some View {
        VStack(spacing: 6) {
            ZStack(alignment: .center) {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(isSelected ? phase.accentColor : phase.accentColor.opacity(0.15))
                    .frame(width: 38, height: 48)
                    .overlay {
                        if isToday {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(phase.accentColor, lineWidth: 2)
                                .shadow(color: phase.accentColor.opacity(0.5), radius: 4)
                        }
                    }
                
                VStack(spacing: 2) {
                    if isPowerWindow {
                        Image(systemName: "bolt.fill")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(isSelected ? .white : phase.accentColor)
                    }
                    
                    Text("\(day)")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(isSelected ? .white : (isToday ? phase.accentColor : .primary))
                }
            }
            
            // Phase Indicator Dot
            Circle()
                .fill(phase.accentColor)
                .frame(width: 4, height: 4)
                .opacity(isToday || isSelected ? 1 : 0.3)
        }
        .scaleEffect(isSelected ? 1.1 : (isToday ? 1.05 : 1.0))
    }
}

private struct TimelineDetailView: View {
    let day: Int
    let phase: CyclePhase
    let isPowerWindow: Bool
    let isToday: Bool
    
    var body: some View {
        HStack(spacing: 16) {
            // Recommendation Icon
            ZStack {
                Circle()
                    .fill(phase.accentColor.opacity(0.2))
                    .frame(width: 44, height: 44)
                
                Image(systemName: isPowerWindow ? "bolt.fill" : phase.symbolName)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(phase.accentColor)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(isPowerWindow ? String(localized: "today.timeline.powerWindow", defaultValue: "Power Window") : phase.localizedName)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                    
                    if isToday {
                        Text("• \(String(localized: "calendar.detail.today"))")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(phase.accentColor)
                    }
                }
                
                Text(isPowerWindow ? String(localized: "today.timeline.powerTip", defaultValue: "Perfektes Fenster für neue Rekorde!") : phase.heroSummary)
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            
            Spacer()
            
            // Qualitative phase tendency
            VStack(alignment: .trailing, spacing: 6) {
                PhaseLevelBadge(icon: "bolt.fill", level: phase.energyLabel, tint: phase.accentColor)
                PhaseLevelBadge(icon: "dumbbell.fill", level: phase.strengthLabel, tint: phase.accentColor.opacity(0.8))
            }
        }
        .padding(14)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct PhaseLevelBadge: View {
    /// SF Symbol name (preferred) or single emoji (legacy fallback)
    let icon: String
    let level: String
    let tint: Color

    /// True when `icon` is an SF Symbol identifier, false for emoji strings.
    private var isSFSymbol: Bool { !icon.contains(where: { $0.unicodeScalars.first?.properties.isEmoji == true }) }

    var body: some View {
        HStack(spacing: 4) {
            if isSFSymbol {
                Image(systemName: icon)
                    .font(.caption2.weight(.semibold))
            } else {
                Text(icon)
                    .font(.caption2)
            }
            Text(level)
                .font(.caption2.weight(.bold))
                .fontDesign(.rounded)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(tint.opacity(0.15), in: Capsule())
        .foregroundStyle(tint)
    }
}

#Preview {
    VStack {
        CycleTimelineView(cycleDay: 14, cycleLength: 28, periodDuration: 5)
            .padding()
        
        Spacer()
    }
    .background(Color.gray.opacity(0.1))
}
