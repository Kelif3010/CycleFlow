import SwiftUI
import SwiftData

struct RegenMusterSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \DailyHealthContext.date, order: .reverse) private var allContexts: [DailyHealthContext]

    // MARK: - Helpers

    private func avg(_ keyPath: KeyPath<DailyHealthContext, Double?>, for phase: CyclePhase) -> Double? {
        let vals = allContexts.filter { $0.phase == phase }.compactMap { $0[keyPath: keyPath] }
        guard vals.count >= 3 else { return nil }
        return vals.reduce(0, +) / Double(vals.count)
    }

    private var totalDaysWithData: Int {
        allContexts.filter { $0.phase != nil }.count
    }

    // Best sleep phase (highest avg sleep duration)
    private var bestSleepPhase: CyclePhase? {
        CyclePhase.allCases.compactMap { phase -> (CyclePhase, Double)? in
            guard let v = avg(\.sleepDurationHours, for: phase) else { return nil }
            return (phase, v)
        }.max(by: { $0.1 < $1.1 })?.0
    }

    // Best HRV phase (highest avg HRV)
    private var bestHRVPhase: CyclePhase? {
        CyclePhase.allCases.compactMap { phase -> (CyclePhase, Double)? in
            guard let v = avg(\.heartRateVariability, for: phase) else { return nil }
            return (phase, v)
        }.max(by: { $0.1 < $1.1 })?.0
    }

    // Comparison sentence
    private var comparisonInsight: String? {
        if let phase = bestSleepPhase, let val = avg(\.sleepDurationHours, for: phase) {
            let hours = Int(val)
            let mins = Int((val - Double(hours)) * 60)
            let timeStr = mins > 0 ? "\(hours)h \(mins)m" : "\(hours)h"
            return "In deiner \(phase.localizedName) schläfst du durchschnittlich am längsten — \(timeStr) pro Nacht."
        }
        if let phase = bestHRVPhase, let val = avg(\.heartRateVariability, for: phase) {
            return "Deine HRV ist in der \(phase.localizedName) am höchsten — durchschnittlich \(Int(val.rounded())) ms."
        }
        return nil
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                if totalDaysWithData < 5 {
                    ContentUnavailableView {
                        Label("Noch keine Daten", systemImage: "moon.zzz.fill")
                    } description: {
                        Text("Verbinde Apple Health, damit CycleFlow Schlaf, HRV und Ruhepuls auslesen kann. Nach einigen Tagen siehst du hier dein Erholungsmuster.")
                    }
                    .padding(.top, 60)
                } else {
                    VStack(spacing: 24) {
                        heroSection
                        phaseBentoSection
                        if let insight = comparisonInsight {
                            comparisonCard(insight: insight)
                        }
                        infoCard
                    }
                    .padding(.horizontal, AppDesign.Spacing.screenPadding)
                    .padding(.bottom, 32)
                }
            }
            .background(AppDesign.Palette.screenBackground.ignoresSafeArea())
            .navigationTitle("Regeneration")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                }
            }
        }
    }

    // MARK: - Hero Section

    private var heroSection: some View {
        ZStack(alignment: .topTrailing) {
            // Ambient glow
            Circle()
                .fill(Color.purple.opacity(0.10))
                .frame(width: 180, height: 180)
                .blur(radius: 50)
                .offset(x: 40, y: -20)
                .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 8) {
                Text("DEIN ERHOLUNGS-RHYTHMUS")
                    .font(.caption.weight(.bold)).fontDesign(.rounded)
                    .tracking(1.2)
                    .foregroundStyle(.secondary)

                Text("Regeneration")
                    .font(.system(size: 32, weight: .heavy, design: .rounded))
                    .foregroundStyle(.primary)

                Text("Basiert auf \(totalDaysWithData) Tagen mit Apple Health Daten.")
                    .font(.system(size: 12, weight: .regular, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.top, 8)
    }

    // MARK: - Phase Bento Section

    private var phaseBentoSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Regeneration nach Phase")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ],
                spacing: 12
            ) {
                ForEach(CyclePhase.allCases) { phase in
                    phaseRegenCard(phase: phase)
                }
            }
        }
    }

    // MARK: - Phase Regen Card

    private func phaseRegenCard(phase: CyclePhase) -> some View {
        let sleep = avg(\.sleepDurationHours, for: phase)
        let hrv = avg(\.heartRateVariability, for: phase)
        let rhr = avg(\.restingHeartRate, for: phase)

        return VStack(alignment: .leading, spacing: 10) {
            // Phase header: color dot + name
            HStack(spacing: 6) {
                Circle()
                    .fill(phase.accentColor)
                    .frame(width: 8, height: 8)
                Text(phase.localizedName)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
            }

            // Sleep
            metricRow(
                icon: "moon.fill",
                label: "Schlaf",
                value: sleep.map { v -> String in
                    let h = Int(v)
                    let m = Int((v - Double(h)) * 60)
                    return m > 0 ? "\(h)h \(m)m" : "\(h)h"
                } ?? "–",
                color: phase.accentColor
            )

            // HRV
            metricRow(
                icon: "waveform.path.ecg",
                label: "HRV",
                value: hrv.map { "\(Int($0.rounded())) ms" } ?? "–",
                color: phase.accentColor
            )

            // Resting HR
            metricRow(
                icon: "heart.fill",
                label: "Ruhepuls",
                value: rhr.map { "\(Int($0.rounded())) bpm" } ?? "–",
                color: phase.accentColor
            )
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(phase.accentColor.opacity(0.12), lineWidth: 1)
        }
    }

    private func metricRow(icon: String, label: String, value: String, color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(color.opacity(0.8))
                .frame(width: 14)
            Text(label)
                .font(.system(size: 11, weight: .regular, design: .rounded))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(value == "–" ? .secondary : .primary)
        }
    }

    // MARK: - Comparison Card

    private func comparisonCard(insight: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.purple.opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: "brain.head.profile")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.purple)
            }

            Text(insight)
                .font(.system(size: 14, weight: .regular, design: .rounded))
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(16)
        .glassStyle(cornerRadius: 20)
    }

    // MARK: - Info Card

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Warum schwankt mein Schlaf?")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)

            Text("Östrogen und Progesteron beeinflussen direkt deinen Schlaf-Wach-Rhythmus. In der Lutealphase steigt Progesteron — das kann die Schlaftiefe beeinflussen und die HRV leicht senken. In der Follikelphase, wenn Östrogen dominiert, schläfst du häufig besser und dein Ruhepuls ist niedriger.")
                .font(.system(size: 14, weight: .regular, design: .rounded))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassStyle(cornerRadius: 24)
    }
}
