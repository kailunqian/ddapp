import StoreKit
import Foundation

/// Manages all StoreKit 2 interactions.
@MainActor
class StoreService: ObservableObject {
    static let lifetimeID   = "com.dumpanddone.pro.lifetime"
    static let monthlyID    = "com.dumpanddone.pro.monthly"

    @Published var products: [Product] = []
    @Published var isPro = false

    private var transactionListener: Task<Void, Never>?

    init() {
        transactionListener = listenForTransactions()
    }

    deinit {
        transactionListener?.cancel()
    }

    // MARK: - Load Products

    func loadProducts() async {
        do {
            let loaded = try await Product.products(for: [Self.lifetimeID, Self.monthlyID])
            products = loaded.sorted { $0.price < $1.price }
            await refreshPurchaseStatus()
        } catch {
            print("StoreService: failed to load products: \(error)")
        }
    }

    // MARK: - Purchase

    func purchase(_ product: Product) async throws {
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            let transaction = try checkVerified(verification)
            await transaction.finish()
            isPro = true
        case .userCancelled:
            break
        case .pending:
            break
        @unknown default:
            break
        }
    }

    // MARK: - Restore

    func restorePurchases() async {
        do {
            try await AppStore.sync()
            await refreshPurchaseStatus()
        } catch {
            print("StoreService: restore failed: \(error)")
        }
    }

    // MARK: - Status Check

    func refreshPurchaseStatus() async {
        var hasPro = false
        for await result in Transaction.currentEntitlements {
            if let transaction = try? checkVerified(result),
               (transaction.productID == Self.lifetimeID || transaction.productID == Self.monthlyID) {
                hasPro = true
            }
        }
        isPro = hasPro
    }

    // MARK: - Transaction Listener

    private func listenForTransactions() -> Task<Void, Never> {
        Task(priority: .background) {
            for await result in Transaction.updates {
                if let transaction = try? self.checkVerified(result) {
                    await transaction.finish()
                    await self.refreshPurchaseStatus()
                }
            }
        }
    }

    // MARK: - Verification Helper

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error):
            throw error
        case .verified(let value):
            return value
        }
    }
}
