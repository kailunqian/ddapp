import StoreKit
import Foundation

/// Thin wrapper around StoreService for SwiftUI views.
@MainActor
class StoreViewModel: ObservableObject {
    private let service = StoreService()

    @Published var products: [Product] = []
    @Published var isPro = false
    @Published var isPurchasing = false
    @Published var purchaseError: String?

    init() {
        // Mirror service state
        Task {
            for await products in service.$products.values {
                self.products = products
            }
        }
        Task {
            for await isPro in service.$isPro.values {
                self.isPro = isPro
            }
        }
    }

    func loadProducts() async {
        await service.loadProducts()
    }

    func purchase(_ product: Product) async {
        isPurchasing = true
        purchaseError = nil
        do {
            try await service.purchase(product)
        } catch {
            purchaseError = error.localizedDescription
        }
        isPurchasing = false
    }

    func restore() async {
        isPurchasing = true
        await service.restorePurchases()
        isPurchasing = false
    }

    var lifetimeProduct: Product? { products.first { $0.id == StoreService.lifetimeID } }
    var monthlyProduct: Product? { products.first { $0.id == StoreService.monthlyID } }
}
