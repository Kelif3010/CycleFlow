import SwiftUI

struct CalendarDayCell: View {
    let day: CalendarViewModel.CalendarDay
    let focusedDay: AccessibilityFocusState<Date?>.Binding
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                VStack(spacing: 6) {
                    Text("\(day.dayNumber)")
                        .font(.system(size: 19, weight: day.isToday ? .bold : .medium, design: .rounded))
                        .foregroundStyle(day.isCurrentMonth ? .primary : .secondary)
                        .opacity(day.isCurrentMonth ? 1.0 : 0.4)

                    // Bottom indicator row: phase predictions + logged workout
                    HStack(spacing: 5) {
                        if day.isPredictedPeriodStart {
                            Image(systemName: "drop.fill")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(CyclePhase.menstruation.accentColor)
                        }
                        if day.isPredictedOvulation {
                            Image(systemName: "sparkles")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(CyclePhase.ovulation.accentColor)
                        }
                        if day.isPredictedPowerWindow {
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(day.phase.accentColor)
                        }
                        if day.hasWorkout {
                            Image(systemName: "dumbbell.fill")
                                .font(.system(size: 7, weight: .bold))
                                .foregroundStyle(day.phase.accentColor.opacity(0.8))
                        }
                    }
                    .frame(height: 10)
                }
                .frame(maxWidth: .infinity, minHeight: 72)
                .background(
                    ZStack {
                        if day.isToday {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(day.phase.accentColor.opacity(0.15))

                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(day.phase.accentColor, lineWidth: 2)
                        } else if day.isCurrentMonth {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(backgroundColor)
                        } else {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(backgroundColor.opacity(0.3))
                        }
                    }
                )
                .overlay {
                    if day.hasTrackedFlow {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(CyclePhase.menstruation.accentColor.opacity(0.5), lineWidth: 1)
                    }
                }

                // Top-right: tracked flow indicator
                if day.hasTrackedFlow {
                    Image(systemName: "drop.fill")
                        .font(.system(size: 8))
                        .foregroundStyle(CyclePhase.menstruation.accentColor)
                        .padding(6)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                }

                // Top-left: PR badge (gold trophy)
                if day.hasPR {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 7, weight: .bold))
                        .foregroundStyle(.yellow)
                        .padding(5)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
        }
        .buttonStyle(.plain)
        .scaleEffect(day.isToday ? 1.02 : 1.0)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(day.date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
        .accessibilityValue(accessibilityValue)
        .accessibilityHint(String(localized: "calendar.openDay"))
        .accessibilityFocused(focusedDay, equals: day.id)
    }

    private var backgroundColor: Color {
        if day.hasTrackedFlow {
            return CyclePhase.menstruation.secondaryColor
        }
        return day.phase.secondaryColor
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
        } else if day.isPredictedPeriodWindow {
            segments.append(String(localized: "calendar.detail.periodWindow", defaultValue: "Im erwarteten Periodenfenster"))
        }

        if day.isPredictedOvulation {
            segments.append(String(localized: "calendar.legend.ovulation"))
        } else if day.isPredictedOvulationWindow {
            segments.append(String(localized: "calendar.detail.ovulationWindow", defaultValue: "Im erwarteten Ovulationsfenster"))
        }
        
        if day.isPredictedPowerWindow {
            segments.append("Power Window")
        }

        if day.hasWorkout {
            segments.append(String(localized: "calendar.accessibility.workout", defaultValue: "Training"))
        }
        if day.hasPR {
            segments.append(String(localized: "calendar.accessibility.pr", defaultValue: "Persönlicher Rekord"))
        }

        return segments.joined(separator: ", ")
    }
}
