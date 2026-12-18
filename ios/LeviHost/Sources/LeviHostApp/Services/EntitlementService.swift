import Foundation
import StoreKit

public struct EntitlementState: Codable, Equatable, Sendable {
    public let isVip: Bool
    public let expiresAt: Int
    public let unlockedSkus: [String]

    enum CodingKeys: String, CodingKey {
        case isVip = "is_vip"
        case expiresAt = "expires_at"
        case unlockedSkus = "unlocked_skus"
    }

    public static let free = EntitlementState(isVip: false, expiresAt: 0, unlockedSkus: [])

    public func toJSONString() -> String {
        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(self),
              let text = String(data: data, encoding: .utf8)
        else {
            return "{\"is_vip\":false,\"expires_at\":0,\"unlocked_skus\":[]}"
        }
        return text
    }
}

@MainActor
public protocol EntitlementProvider: AnyObject {
    var currentEntitlements: EntitlementState { get }
    var availableProducts: [Product] { get }
    var onEntitlementsChanged: ((EntitlementState) -> Void)? { get set }

    func start() async
    func purchase(sku: String) async throws
    func restorePurchases() async throws
}

@MainActor
public final class StoreKit2EntitlementProvider: EntitlementProvider {
    public nonisolated static let defaultProductIds: Set<String> = [
        "com.godogen.levistrongest.vip.monthly",
        "com.godogen.levistrongest.vip.yearly",
        "com.godogen.levistrongest.remove_ads",
    ]
    private static let cacheKey = "levi.entitlements.cache"

    public private(set) var currentEntitlements: EntitlementState
    public private(set) var availableProducts: [Product] = []
    public var onEntitlementsChanged: ((EntitlementState) -> Void)?

    private let productIds: Set<String>
    private let keychain: KeychainStore
    private var updatesTask: Task<Void, Never>?

    public init(
        productIds: Set<String> = StoreKit2EntitlementProvider.defaultProductIds,
        keychain: KeychainStore = .shared
    ) {
        self.productIds = productIds
        self.keychain = keychain
        self.currentEntitlements = Self.loadCached(keychain: keychain)
    }

    deinit {
        updatesTask?.cancel()
    }

    public func start() async {
        updatesTask?.cancel()
        updatesTask = Task { [weak self] in
            for await verificationResult in Transaction.updates {
                guard let self else { break }
                if case .verified(let transaction) = verificationResult {
                    await transaction.finish()
                    await self.refreshEntitlements()
                }
            }
        }
        await loadProducts()
        await refreshEntitlements()
    }

    public func loadProducts() async {
        do {
            let products = try await Product.products(for: productIds)
            self.availableProducts = products.sorted { $0.price < $1.price }
        } catch {
            print("[StoreKit2] Failed to fetch products: \(error.localizedDescription)")
        }
    }

    public func purchase(sku: String) async throws {
        if availableProducts.isEmpty {
            await loadProducts()
        }
        guard let product = availableProducts.first(where: { $0.id == sku }) else {
            throw NSError(
                domain: "StoreKit2EntitlementProvider",
                code: 404,
                userInfo: [NSLocalizedDescriptionKey: "Product not found: \(sku)"]
            )
        }
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            if case .verified(let transaction) = verification {
                await transaction.finish()
                await refreshEntitlements()
            }
        case .userCancelled, .pending:
            break
        @unknown default:
            break
        }
    }

    public func restorePurchases() async throws {
        try await AppStore.sync()
        await refreshEntitlements()
    }

    public func refreshEntitlements() async {
        var unlocked: Set<String> = []
        var latestExpiration: Int = 0
        var vipActive = false

        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else { continue }
            guard transaction.revocationDate == nil else { continue }

            unlocked.insert(transaction.productID)
            if transaction.productID.contains(".vip.") {
                vipActive = true
                if let exp = transaction.expirationDate {
                    latestExpiration = max(latestExpiration, Int(exp.timeIntervalSince1970))
                }
            }
        }

        let updated = EntitlementState(
            isVip: vipActive,
            expiresAt: latestExpiration,
            unlockedSkus: Array(unlocked).sorted()
        )
        currentEntitlements = updated
        saveCache(updated)
        onEntitlementsChanged?(updated)
    }

    private func saveCache(_ state: EntitlementState) {
        keychain.setString(state.toJSONString(), forKey: Self.cacheKey)
    }

    private static func loadCached(keychain: KeychainStore) -> EntitlementState {
        guard let text = keychain.getString(forKey: cacheKey),
              let data = text.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(EntitlementState.self, from: data)
        else {
            return .free
        }
        return decoded
    }
}
