import SwiftUI
import StoreKit

struct PaywallSheet: View {
    @Environment(PurchaseManager.self) private var purchaseManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private let features: [(icon: String, title: String)] = [
        ("chart.line.uptrend.xyaxis", "Persönliche Muster & Trainingsanalyse"),
        ("chart.bar.doc.horizontal", "Zyklusvergleich: Aktuell vs. Letzter vs. Ø"),
        ("scope", "Vorhersagegenauigkeit"),
        ("scalemass", "Gewichtstrend-Chart"),
        ("square.grid.2x2", "Mesozyklus-Periodisierung"),
        ("square.and.arrow.up", "Datenexport (CSV)"),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    heroHeader
                    featuresCard
                    productsSection
                    restoreButton
                    policyLinks
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 48)
            }
            .background(AppDesign.Palette.screenBackground)
            .navigationTitle(String(localized: "paywall.title", defaultValue: "CycleFlow Premium"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                            .font(.title3)
                    }
                    .accessibilityLabel(String(localized: "common.close", defaultValue: "Schließen"))
                }
            }
        }
        .task {
            await purchaseManager.loadProducts()
        }
        .alert(
            String(localized: "paywall.pending.title", defaultValue: "Freigabe ausstehend"),
            isPresented: Binding(
                get: { purchaseManager.hasPendingPurchase },
                set: { if !$0 { purchaseManager.hasPendingPurchase = false } }
            )
        ) {
            Button(String(localized: "common.ok", defaultValue: "OK"), role: .cancel) {
                purchaseManager.hasPendingPurchase = false
            }
        } message: {
            Text(String(localized: "paywall.pending.message",
                        defaultValue: "Dein Kauf wartet auf die Freigabe durch einen Erziehungsberechtigten. Du erhältst eine Benachrichtigung, sobald er genehmigt wurde."))
        }
    }

    // MARK: - Hero

    private var heroHeader: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [Color.purple.opacity(0.3), Color.pink.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)
                Image(systemName: "crown.fill")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color.purple, Color.pink],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            Text(String(localized: "paywall.hero.title", defaultValue: "Verstehe deinen Körper tiefer"))
                .font(.title2.weight(.bold))
                .multilineTextAlignment(.center)

            Text(String(localized: "paywall.hero.subtitle", defaultValue: "Schalte alle Analysen, Muster-Erkennungen und Vergleiche frei — dauerhaft oder monatlich."))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }

    // MARK: - Features

    private var featuresCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(String(localized: "paywall.features.title", defaultValue: "Enthaltene Premium-Features"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .padding(.leading, 4)

            VStack(alignment: .leading, spacing: 10) {
                ForEach(features, id: \.title) { feature in
                    HStack(spacing: 12) {
                        Image(systemName: feature.icon)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.purple)
                            .frame(width: 22)
                        Text(feature.title)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "checkmark")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.green)
                    }
                }
            }
            .padding(16)
            .background(AppDesign.Palette.cardBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    // MARK: - Products

    @ViewBuilder private var productsSection: some View {
        VStack(spacing: 10) {
            if purchaseManager.isLoadingProducts {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(20)
            } else if purchaseManager.products.isEmpty {
                Text(String(localized: "paywall.products.unavailable", defaultValue: "Produkte werden geladen…"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(20)
            } else {
                ForEach(purchaseManager.products, id: \.id) { product in
                    productRow(for: product)
                }
            }

            if let error = purchaseManager.purchaseError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.top, 4)
            }

            if purchaseManager.products.isEmpty == false {
                subscriptionTermsNote
            }
        }
    }

    /// Required by App Store Review for auto-renewable subscriptions.
    private var subscriptionTermsNote: some View {
        Text(String(
            localized: "paywall.subscriptionTerms",
            defaultValue: "Abonnements verlängern sich automatisch zum angegebenen Preis, bis du sie mindestens 24 Stunden vor Ende des Abrechnungszeitraums in den App-Store-Einstellungen kündigst. Mit dem Kauf stimmst du unseren Nutzungsbedingungen und der Datenschutzerklärung zu."
        ))
        .font(.caption2)
        .foregroundStyle(.tertiary)
        .multilineTextAlignment(.center)
        .padding(.top, 4)
    }

    private func productRow(for product: Product) -> some View {
        let isAnnual = product.id == PurchaseManager.ProductID.annual
        return Button {
            Task { await purchaseManager.purchase(product) }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(product.displayName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        if isAnnual {
                            Text(String(localized: "paywall.product.bestValue", defaultValue: "Bestes Angebot"))
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Color.purple, in: Capsule())
                        }
                    }
                    Text(product.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if purchaseManager.isPurchasing {
                    ProgressView()
                        .padding(.horizontal, 4)
                } else {
                    Text(product.displayPrice)
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(isAnnual ? Color.white : Color.purple)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            isAnnual ? Color.purple : Color.purple.opacity(0.1),
                            in: Capsule()
                        )
                }
            }
            .padding(16)
            .background(
                AppDesign.Palette.cardBackground,
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
            .overlay {
                if isAnnual {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.purple.opacity(0.4), lineWidth: 1.5)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(purchaseManager.isPurchasing)
    }

    // MARK: - Restore

    private var restoreButton: some View {
        Button {
            Task { await purchaseManager.restorePurchases() }
        } label: {
            if purchaseManager.isRestoring {
                ProgressView()
            } else {
                Text(String(localized: "paywall.restore", defaultValue: "Käufe wiederherstellen"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .disabled(purchaseManager.isRestoring)
    }

    // MARK: - Policy Links

    private var policyLinks: some View {
        HStack(spacing: 16) {
            Link(String(localized: "paywall.terms", defaultValue: "Nutzungsbedingungen"),
                 destination: URL(string: "https://cycleflow.app/terms")!)
            Text("·").foregroundStyle(.secondary)
            Link(String(localized: "paywall.privacy", defaultValue: "Datenschutz"),
                 destination: URL(string: "https://cycleflow.app/privacy")!)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}
