import StoreKit
import Observation
import OSLog

/// StoreKit 2 purchase and entitlement manager.
/// Singleton — access via `PurchaseManager.shared`.
@MainActor
@Observable
final class PurchaseManager {

    // MARK: - Product IDs

    enum ProductID {
        static let monthly  = "cycleflow.premium.monthly"
        static let annual   = "cycleflow.premium.annual"
        static let lifetime = "cycleflow.premium.lifetime"
        static let all: [String] = [monthly, annual, lifetime]
    }

    // MARK: - Singleton

    static let shared = PurchaseManager()
    private init() {}

    // MARK: - State

    var products: [Product] = []
    var purchasedProductIDs: Set<String> = []
    var isLoadingProducts = false
    var isPurchasing = false
    var isRestoring = false
    var purchaseError: String?
    /// True while an Ask-to-Buy / parental approval is outstanding.
    var hasPendingPurchase = false

    var isPremium: Bool {
        #if DEBUG
        if Self.debugPremiumOverrideEnabled(
            environment: ProcessInfo.processInfo.environment,
            arguments: ProcessInfo.processInfo.arguments
        ) || UserDefaults.standard.bool(forKey: "debug.forcePremium") {
            return true
        }
        #endif
        return !purchasedProductIDs.isEmpty
    }

    var monthlyProduct: Product?  { products.first { $0.id == ProductID.monthly } }
    var annualProduct: Product?   { products.first { $0.id == ProductID.annual } }
    var lifetimeProduct: Product? { products.first { $0.id == ProductID.lifetime } }

    private let logger = Logger(subsystem: "Ken.CycleFlow2", category: "Purchases")

    // MARK: - Load Products

    func loadProducts() async {
        // Allow retry when products is empty (covers first launch AND previous failures).
        guard products.isEmpty && !isLoadingProducts else { return }
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        do {
            products = try await Product.products(for: ProductID.all)
                .sorted { $0.price < $1.price }
            logger.info("Loaded \(self.products.count) products")
        } catch {
            logger.error("Product load failed: \(error.localizedDescription, privacy: .public)")
            // products stays empty so the next loadProducts() call can retry.
        }
    }

    // MARK: - Purchase

    func purchase(_ product: Product) async {
        purchaseError = nil
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await updateEntitlements()
                await transaction.finish()
                logger.info("Purchase succeeded: \(product.id, privacy: .public)")
            case .userCancelled:
                break
            case .pending:
                hasPendingPurchase = true
                logger.info("Purchase pending (Ask to Buy): \(product.id, privacy: .public)")
            @unknown default:
                break
            }
        } catch {
            logger.error("Purchase error: \(error.localizedDescription, privacy: .public)")
            purchaseError = error.localizedDescription
        }
    }

    // MARK: - Restore

    func restorePurchases() async {
        purchaseError = nil
        isRestoring = true
        defer { isRestoring = false }
        do {
            try await AppStore.sync()
            await updateEntitlements()
            logger.info("Restore completed. isPremium=\(self.isPremium)")
        } catch {
            logger.error("Restore failed: \(error.localizedDescription, privacy: .public)")
            purchaseError = error.localizedDescription
        }
    }

    // MARK: - Entitlements

    func updateEntitlements() async {
        var purchased = Set<String>()
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.revocationDate == nil {
                purchased.insert(transaction.productID)
            }
        }
        #if DEBUG
        // Premium im Debug-Build lokal freischalten:
        // - Umgebungsvariable `CF_FORCE_PREMIUM=1|true|yes|on`
        // - Startargument `-CFForcePremium`
        // - UserDefaults `debug.forcePremium=true`
        let forcePremium =
            Self.debugPremiumOverrideEnabled(
                environment: ProcessInfo.processInfo.environment,
                arguments: ProcessInfo.processInfo.arguments
            ) ||
            UserDefaults.standard.bool(forKey: "debug.forcePremium")

        if forcePremium {
            // Künstliche Produktkennung nur für lokale Debug-Tests.
            purchased.insert("debug.premium")
            logger.info("DEBUG premium override active (CF_FORCE_PREMIUM / -CFForcePremium / debug.forcePremium)")
        }
        #endif
        purchasedProductIDs = purchased
    }

    // MARK: - Verification

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let value): return value
        case .unverified(_, let error): throw error
        }
    }

    #if DEBUG
    private static func debugPremiumOverrideEnabled(
        environment: [String: String],
        arguments: [String]
    ) -> Bool {
        if arguments.contains("-CFForcePremium") {
            return true
        }

        guard let rawValue = environment["CF_FORCE_PREMIUM"]?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased(),
            rawValue.isEmpty == false else {
            return false
        }

        switch rawValue {
        case "0", "false", "no", "off":
            return false
        default:
            return true
        }
    }
    #endif
}
