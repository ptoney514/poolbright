import Foundation
import StoreKit

@MainActor
@Observable
final class EntitlementManager {
    static let shared = EntitlementManager()

    enum AccessTier: String {
        case free
        case complimentary
        case pro
    }

    enum PremiumFeature {
        case aiRecommendations
        case advancedInsights
        case missionCoach
        case weatherAutomation
        case cloudSync
    }

    enum EntitlementError: LocalizedError {
        case unverifiedTransaction

        var errorDescription: String? {
            switch self {
            case .unverifiedTransaction:
                return "Unable to verify transaction."
            }
        }
    }

    private let productIDs = [
        "com.poolbright.pro.monthly",
        "com.poolbright.pro.yearly"
    ]

    var products: [Product] = []
    var activeProductIDs: Set<String> = []
    var manualCompAccess = false
    var manualCompReason: String?
    var manualCompExpiresAt: Date?
    var appStoreServerAccess = false
    var appStoreServerExpiresAt: Date?
    var isLoadingProducts = false
    var isRefreshingEntitlements = false
    var lastErrorMessage: String?

    var hasStoreKitAccess: Bool {
        !activeProductIDs.isEmpty
    }

    var accessTier: AccessTier {
        if hasStoreKitAccess || appStoreServerAccess {
            return .pro
        }
        if manualCompAccess {
            return .complimentary
        }
        return .free
    }

    var hasProAccess: Bool {
        accessTier != .free
    }

    private var updatesTask: Task<Void, Never>?
    private var didBootstrap = false
    private var lastManualCompSyncAt: Date?
    private let manualCompSyncInterval: TimeInterval = 5 * 60

    func start() {
        guard !didBootstrap else { return }
        didBootstrap = true

        updatesTask = observeTransactionUpdates()

        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    func hasAccess(to feature: PremiumFeature) -> Bool {
        switch feature {
        case .aiRecommendations, .advancedInsights, .missionCoach, .weatherAutomation, .cloudSync:
            return hasProAccess
        }
    }

    func resetCachedAccess() {
        activeProductIDs = []
        manualCompAccess = false
        manualCompReason = nil
        manualCompExpiresAt = nil
        appStoreServerAccess = false
        appStoreServerExpiresAt = nil
        lastManualCompSyncAt = nil
    }

    func loadProducts() async {
        guard !isLoadingProducts else { return }
        isLoadingProducts = true
        defer { isLoadingProducts = false }

        do {
            products = try await Product.products(for: productIDs)
            lastErrorMessage = nil
        } catch {
            lastErrorMessage = error.localizedDescription
        }
    }

    func refreshEntitlements() async {
        guard !isRefreshingEntitlements else { return }
        isRefreshingEntitlements = true
        defer { isRefreshingEntitlements = false }

        var refreshed: Set<String> = []

        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else {
                continue
            }
            if isTransactionActive(transaction) {
                refreshed.insert(transaction.productID)
            }
        }

        activeProductIDs = refreshed

        await refreshManualCompStatus()
    }

    @discardableResult
    func purchase(_ product: Product) async throws -> Product.PurchaseResult {
        let result = try await product.purchase()
        switch result {
        case .success(let verificationResult):
            guard case .verified(let transaction) = verificationResult else {
                throw EntitlementError.unverifiedTransaction
            }
            await transaction.finish()
            await refreshEntitlements()
        case .pending, .userCancelled:
            break
        @unknown default:
            break
        }
        return result
    }

    func restorePurchases() async throws {
        try await AppStore.sync()
        await refreshEntitlements()
    }

    private func observeTransactionUpdates() -> Task<Void, Never> {
        Task.detached(priority: .background) { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                await self.handleTransactionUpdate(result)
            }
        }
    }

    private func handleTransactionUpdate(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = result else { return }
        await transaction.finish()
        await refreshEntitlements()
    }

    private func isTransactionActive(_ transaction: Transaction) -> Bool {
        if transaction.revocationDate != nil { return false }
        if transaction.isUpgraded { return false }
        if let expirationDate = transaction.expirationDate, expirationDate < Date() {
            return false
        }
        return true
    }

    private func refreshManualCompStatus() async {
        var resolvedManualComp = AuthManager.shared.hasManualCompAccess
        var resolvedReason = AuthManager.shared.manualCompReason
        var resolvedExpiresAt = AuthManager.shared.manualCompExpiresAt
        var resolvedAppStoreServerAccess = appStoreServerAccess
        var resolvedAppStoreServerExpiresAt = appStoreServerExpiresAt

        if !AuthManager.shared.isAuthenticated {
            lastManualCompSyncAt = nil
            resolvedAppStoreServerAccess = false
            resolvedAppStoreServerExpiresAt = nil
        }

        let shouldSyncFromBackend: Bool
        if let lastManualCompSyncAt {
            shouldSyncFromBackend = Date().timeIntervalSince(lastManualCompSyncAt) >= manualCompSyncInterval
        } else {
            shouldSyncFromBackend = true
        }

        if AuthManager.shared.isAuthenticated, shouldSyncFromBackend {
            do {
                if let persistedToken = KeychainTokenStore.readToken() {
                    await APIClient.shared.setAuthToken(persistedToken)
                }
                if let refreshToken = KeychainTokenStore.readRefreshToken() {
                    await APIClient.shared.setRefreshToken(refreshToken)
                }

                let response: APIEntitlementsResponse
                if let receiptData = currentAppStoreReceiptData() {
                    response = try await APIClient.shared.syncAppStoreReceipt(receiptData: receiptData)
                } else {
                    response = try await APIClient.shared.fetchEntitlements()
                }
                resolvedManualComp = response.manualComp
                resolvedReason = response.manualCompReason
                resolvedExpiresAt = response.manualCompExpiresAt
                resolvedAppStoreServerAccess = response.appStoreActive
                resolvedAppStoreServerExpiresAt = response.appStoreExpiresAt
                AuthManager.shared.setManualCompEntitlement(
                    isEnabled: resolvedManualComp,
                    reason: resolvedReason,
                    expiresAt: resolvedExpiresAt
                )
            } catch let apiError as APIClient.APIError {
                // Keep cached entitlement if backend endpoint is unavailable.
                switch apiError {
                case .serverError(let code, _) where code == 404:
                    break
                default:
                    break
                }
            } catch {
                // Best effort only. StoreKit still controls access if present.
            }
            lastManualCompSyncAt = Date()
        }

        manualCompAccess = resolvedManualComp
        manualCompReason = resolvedReason
        manualCompExpiresAt = resolvedExpiresAt
        appStoreServerAccess = resolvedAppStoreServerAccess
        appStoreServerExpiresAt = resolvedAppStoreServerExpiresAt
    }

    private func currentAppStoreReceiptData() -> String? {
        guard let receiptURL = Bundle.main.appStoreReceiptURL else {
            return nil
        }
        guard let receiptData = try? Data(contentsOf: receiptURL), !receiptData.isEmpty else {
            return nil
        }
        return receiptData.base64EncodedString()
    }
}
