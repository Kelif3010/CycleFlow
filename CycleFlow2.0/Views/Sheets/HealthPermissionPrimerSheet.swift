import SwiftUI

struct HealthPermissionPrimerSheet: View {
    let authorizationState: HealthKitManager.AuthorizationState
    let onPrimaryAction: () -> Void
    let onSecondaryAction: () -> Void

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 14) {
                    Image(systemName: authorizationState == .denied ? "gearshape.2.fill" : "heart.text.square.fill")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 72, height: 72)
                        .background(
                            LinearGradient(
                                colors: [Color.red, Color.orange],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
                        )

                    Text(title)
                        .font(.largeTitle.bold())
                        .fontDesign(.rounded)

                    Text(message)
                        .font(.body)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 14) {
                    BenefitRow(symbol: "arrow.triangle.2.circlepath", text: String(localized: "settings.primer.benefit.sync"))
                    BenefitRow(symbol: "square.and.arrow.down.fill", text: String(localized: "settings.primer.benefit.import"))
                    BenefitRow(symbol: "waveform.path.ecg", text: String(localized: "settings.primer.benefit.insight"))
                }
                .padding(20)
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))

                Spacer()

                VStack(spacing: 12) {
                    Button(action: onPrimaryAction) {
                        Text(primaryButtonTitle)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .foregroundStyle(.white)
                    }

                    Button(action: onSecondaryAction) {
                        Text(String(localized: "settings.primer.secondary"))
                            .fontWeight(.medium)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    }
                }
            }
            .padding(24)
            .navigationTitle(String(localized: "settings.primer.navigation"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var title: String {
        switch authorizationState {
        case .unknown:
            return String(localized: "settings.primer.title")
        case .denied:
            return String(localized: "settings.primer.deniedTitle")
        case .unavailable:
            return String(localized: "settings.primer.unavailableTitle")
        case .authorized:
            return String(localized: "settings.primer.title")
        }
    }

    private var message: String {
        switch authorizationState {
        case .unknown:
            return String(localized: "settings.primer.body")
        case .denied:
            return String(localized: "settings.primer.deniedBody")
        case .unavailable:
            return String(localized: "settings.primer.unavailableBody")
        case .authorized:
            return String(localized: "settings.primer.body")
        }
    }

    private var primaryButtonTitle: String {
        switch authorizationState {
        case .denied:
            return String(localized: "settings.openSettings")
        case .unavailable:
            return String(localized: "settings.primer.unavailablePrimary")
        case .unknown, .authorized:
            return String(localized: "settings.primer.primary")
        }
    }
}

private struct BenefitRow: View {
    let symbol: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .foregroundStyle(Color.accentColor)
                .frame(width: 20)
            Text(text)
                .foregroundStyle(.primary)
        }
    }
}
