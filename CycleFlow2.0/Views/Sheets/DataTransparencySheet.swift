import SwiftUI

struct DataTransparencySheet: View {
    @Environment(\.dismiss) private var dismiss

    let onExport: () -> Void
    let onDelete: () -> Void

    @State private var showDeleteConfirmation = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    heroStatement
                    localDataSection
                    healthKitSection
                    recommendationsSection
                    actionSection
                    footerBadge
                }
                .padding(AppDesign.Spacing.screenPadding)
                .padding(.bottom, 40)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle(String(localized: "transparency.title", defaultValue: "Deine Daten"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Fertig")) { dismiss() }
                }
            }
        }
    }

    // MARK: - Hero

    private var heroStatement: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.green.opacity(0.14))
                        .frame(width: 52, height: 52)
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.green)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "transparency.hero.title", defaultValue: "Deine Daten gehören dir"))
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(.primary)
                    Text(String(localized: "transparency.hero.subtitle", defaultValue: "Kein Account. Keine Cloud-Pflicht. Keine Weitergabe."))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color.green.opacity(0.10), Color.teal.opacity(0.06)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Color.green.opacity(0.15), lineWidth: 1)
        }
    }

    // MARK: - Local Data

    private var localDataSection: some View {
        transparencySection(
            icon: "internaldrive.fill",
            iconColor: .blue,
            title: String(localized: "transparency.local.title", defaultValue: "Lokal auf deinem Gerät gespeichert")
        ) {
            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "transparency.local.intro", defaultValue: "Folgende Daten werden ausschließlich lokal in der App gespeichert:"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 6) {
                    ForEach(localDataItems, id: \.self) { item in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "circle.fill")
                                .font(.system(size: 5))
                                .foregroundStyle(.blue)
                                .padding(.top, 6)
                            Text(item)
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                        }
                    }
                }

                Divider()

                Text(String(localized: "transparency.local.icloud", defaultValue: "Optional kannst du iCloud-Sync in den iOS-Einstellungen aktivieren. Dann werden deine Daten Ende-zu-Ende verschlüsselt in deiner persönlichen iCloud gespeichert."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private let localDataItems: [String] = [
        String(localized: "transparency.local.item.cycles", defaultValue: "Zyklusdaten & Periodeneinträge"),
        String(localized: "transparency.local.item.workouts", defaultValue: "Trainingseinheiten & Leistungsdaten"),
        String(localized: "transparency.local.item.weight", defaultValue: "Gewichtsmessungen"),
        String(localized: "transparency.local.item.checkins", defaultValue: "Morning Check-ins"),
        String(localized: "transparency.local.item.settings", defaultValue: "Einstellungen & Präferenzen"),
    ]

    // MARK: - HealthKit

    private var healthKitSection: some View {
        transparencySection(
            icon: "heart.fill",
            iconColor: .red,
            title: String(localized: "transparency.healthkit.title", defaultValue: "Von Apple Health gelesen")
        ) {
            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "transparency.healthkit.intro", defaultValue: "Wenn du die HealthKit-Verbindung aktiviert hast, liest die App folgende Werte — ausschließlich lesend, niemals schreibend:"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 6) {
                    ForEach(healthKitItems, id: \.self) { item in
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: "circle.fill")
                                .font(.system(size: 5))
                                .foregroundStyle(.red)
                                .padding(.top, 6)
                            Text(item)
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                        }
                    }
                }

                Text(String(localized: "transparency.healthkit.note", defaultValue: "Du kannst den Zugriff jederzeit in iOS-Einstellungen → Datenschutz → Gesundheit widerrufen."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private let healthKitItems: [String] = [
        String(localized: "transparency.healthkit.item.sleep", defaultValue: "Schlafdauer, Bettzeit & Aufstehzeit"),
        String(localized: "transparency.healthkit.item.hrv", defaultValue: "Herzratenvariabilität (HRV)"),
        String(localized: "transparency.healthkit.item.rhr", defaultValue: "Ruhepuls"),
        String(localized: "transparency.healthkit.item.steps", defaultValue: "Schritte"),
        String(localized: "transparency.healthkit.item.temp", defaultValue: "Körpertemperatur"),
        String(localized: "transparency.healthkit.item.energy", defaultValue: "Aktive Energie"),
        String(localized: "transparency.healthkit.item.weight", defaultValue: "Gewicht"),
    ]

    // MARK: - Recommendations

    private var recommendationsSection: some View {
        transparencySection(
            icon: "cpu.fill",
            iconColor: .purple,
            title: String(localized: "transparency.recs.title", defaultValue: "Wie Empfehlungen entstehen")
        ) {
            VStack(alignment: .leading, spacing: 8) {
                Text(String(localized: "transparency.recs.body", defaultValue: "Alle Empfehlungen werden direkt auf deinem Gerät berechnet — ohne Server, ohne externe KI, ohne dass deine Daten die App verlassen. Die Grundlage ist immer eine Kombination aus deiner aktuellen Zyklusphase und deinen geloggten Daten. Es gibt keine Black-Box."))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Actions

    private var actionSection: some View {
        VStack(spacing: 12) {
            Button {
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    onExport()
                }
            } label: {
                Label(
                    String(localized: "transparency.action.export", defaultValue: "Daten exportieren"),
                    systemImage: "square.and.arrow.up"
                )
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.teal)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.teal.opacity(0.10), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.teal.opacity(0.20), lineWidth: 1)
                }
            }
            .buttonStyle(.plain)

            Button {
                showDeleteConfirmation = true
            } label: {
                Label(
                    String(localized: "transparency.action.delete", defaultValue: "Lokale Daten löschen"),
                    systemImage: "trash"
                )
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.red)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.red.opacity(0.15), lineWidth: 1)
                }
            }
            .buttonStyle(.plain)
            .confirmationDialog(
                String(localized: "transparency.delete.confirm.title", defaultValue: "Alle lokalen Daten löschen?"),
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button(String(localized: "transparency.delete.confirm.action", defaultValue: "Daten löschen"), role: .destructive) {
                    dismiss()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        onDelete()
                    }
                }
                Button(String(localized: "common.cancel", defaultValue: "Abbrechen"), role: .cancel) {}
            } message: {
                Text(String(localized: "transparency.delete.confirm.message", defaultValue: "Dieser Vorgang kann nicht rückgängig gemacht werden. Deine HealthKit-Daten bleiben erhalten."))
            }
        }
    }

    // MARK: - Footer Badge

    private var footerBadge: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.seal.fill")
                .foregroundStyle(.green)
            Text(String(localized: "transparency.footer", defaultValue: "Kein Account erforderlich. Keine Werbung. Keine Weitergabe an Dritte."))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .center)
        .multilineTextAlignment(.center)
        .padding(16)
        .background(Color.green.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Section Helper

@ViewBuilder
private func transparencySection<Content: View>(
    icon: String,
    iconColor: Color,
    title: String,
    @ViewBuilder content: () -> Content
) -> some View {
    VStack(alignment: .leading, spacing: 10) {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(iconColor)
            Text(title)
                .font(.headline.weight(.semibold))
        }

        content()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.05), lineWidth: 1)
            }
    }
}
