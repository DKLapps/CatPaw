import StoreKit

/// The real-money gem packs (consumables). Product IDs match the bundled
/// `CatPaw.storekit` configuration; in production they come from App Store Connect.
enum GemPack: String, CaseIterable {
    case small = "com.dakacom.catpaw.gems.small"
    case medium = "com.dakacom.catpaw.gems.medium"
    case large = "com.dakacom.catpaw.gems.large"

    var gems: Int {
        switch self {
        case .small: return 50
        case .medium: return 150
        case .large: return 500
        }
    }
}

/// Loads the gem-pack products and processes purchases via StoreKit 2.
@MainActor
final class StoreKitManager: ObservableObject {
    @Published private(set) var products: [Product] = []

    /// Called with the gem amount when a purchase is verified.
    var onGrantGems: ((Int) -> Void)?

    /// Loads products from the store, sorted by gem amount.
    func load() async {
        let ids = Set(GemPack.allCases.map(\.rawValue))
        let loaded = (try? await Product.products(for: ids)) ?? []
        products = loaded.sorted { gems(for: $0) < gems(for: $1) }
    }

    /// Gem amount granted by a product.
    func gems(for product: Product) -> Int {
        GemPack(rawValue: product.id)?.gems ?? 0
    }

    /// Attempts to buy `product`; grants gems on a verified transaction.
    func purchase(_ product: Product) async {
        guard let result = try? await product.purchase() else { return }
        switch result {
        case let .success(verification):
            if case let .verified(transaction) = verification {
                if let pack = GemPack(rawValue: transaction.productID) {
                    onGrantGems?(pack.gems)
                }
                await transaction.finish()
            }
        case .userCancelled, .pending:
            break
        @unknown default:
            break
        }
    }
}
