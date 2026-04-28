import SwiftUI
import SwiftData

struct TrainingPlanSheet: View {
    @Environment(\.dismiss) private var dismiss

    let phase: CyclePhase
    let cycleDay: Int
    let dailyDecision: TodayViewModel.DailyDecision
    let checkin: MorningCheckinData?
    let settings: CycleSettings
    let records: [CycleRecord]

    @Query(sort: \WorkoutEntry.date, order: .reverse) private var workouts: [WorkoutEntry]
    @State private var showingWorkoutLog = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 36) {
                    
                    // Action Hero
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("\(phase.localizedName) · Tag \(cycleDay)")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(phase.accentColor)
                                .textCase(.uppercase)
                                .tracking(1.2)
                            Spacer()
                            Image(systemName: kindSymbol)
                                .font(.appHeadline)
                                .foregroundStyle(phase.accentColor.opacity(0.4))
                        }
                        
                        Text(dailyDecision.kind.primaryActionHint)
                            .font(.system(size: 46, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                            .lineLimit(3)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        if dailyDecision.isAdjustedByCheckin {
                            HStack(spacing: 6) {
                                Image(systemName: "person.crop.circle.badge.checkmark")
                                    .font(.caption.weight(.bold))
                                Text(String(localized: "training.plan.adjustedByCheckin", defaultValue: "Angepasst durch heutigen Check-in"))
                                    .font(.caption.weight(.bold))
                            }
                            .foregroundStyle(phase.accentColor)
                            .padding(.top, 4)
                        }
                    }
                    .padding(.top, 20)

                    // The Plan (Bullet Points)
                    VStack(alignment: .leading, spacing: 20) {
                        Text(String(localized: "training.plan.suggestion.title", defaultValue: "Fokus für heute"))
                            .font(.title3.weight(.bold))
                        
                        VStack(alignment: .leading, spacing: 16) {
                            bulletPoint(icon: "target", text: dailyDecision.trainingGoal.localizedName)
                            bulletPoint(icon: "figure.run", text: dailyDecision.kind.workoutSuggestion(for: phase, goal: dailyDecision.trainingGoal))
                            bulletPoint(icon: "quote.bubble", text: dailyDecision.kind.coachTip)
                        }
                    }

                    Spacer(minLength: 40)
                }
                .padding(AppDesign.Spacing.screenPadding)
            }
            .safeAreaInset(edge: .bottom) {
                // Dominant CTA Button
                VStack(spacing: 16) {
                    Button {
                        showingWorkoutLog = true
                    } label: {
                        Text(String(localized: "training.plan.log.cta", defaultValue: "Training loggen"))
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 20)
                            .background(phase.accentColor, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                            .shadow(color: phase.accentColor.opacity(0.3), radius: 12, y: 8)
                    }
                    .buttonStyle(ScaleButtonStyle())
                    
                    Text(String(localized: "training.plan.trust", defaultValue: "Passe die Intensität immer an dein heutiges Körpergefühl an."))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal, AppDesign.Spacing.screenPadding)
                .padding(.top, 20)
                .padding(.bottom, 16)
                .background(
                    LinearGradient(
                        colors: [
                            phase.accentColor.opacity(0.0),
                            phase.accentColor.opacity(0.02),
                            phase.accentColor.opacity(0.04)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .ignoresSafeArea()
                )
            }
            .background(phase.accentColor.opacity(0.03))
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .sheet(isPresented: $showingWorkoutLog) {
                WorkoutLogSheet(
                    settings: settings,
                    records: records,
                    workouts: workouts
                )
            }
        }
    }

    private func bulletPoint(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(phase.accentColor.opacity(0.7))
                .frame(width: 24)
            
            Text(text)
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(4)
        }
    }

    private var kindSymbol: String {
        switch dailyDecision.kind {
        case .push: return "bolt.fill"
        case .moderate: return "figure.walk"
        case .recovery: return "figure.mind.and.body"
        }
    }
}
