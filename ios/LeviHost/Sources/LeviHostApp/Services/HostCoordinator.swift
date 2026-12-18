import Foundation
import StoreKit
#if canImport(UIKit)
import UIKit
#endif

/// Central @MainActor coordinator bridging SwiftUI views, Apple services, and NativeBridge.
@MainActor
public final class HostCoordinator: ObservableObject {
    public static let shared = HostCoordinator()

    @Published public private(set) var profile: PlayerProfile
    @Published public private(set) var entitlements: EntitlementState
    @Published public private(set) var products: [Product] = []
    @Published public var isPaywallPresented: Bool = false
    @Published public var paywallSource: String = ""
    @Published public var statusMessage: String?

    private let authProvider: AuthProvider
    private let entitlementProvider: EntitlementProvider
    private let cloudSaveProvider: CloudSaveProvider
    private let keychain: KeychainStore

    public var onPushProfileToGodot: ((String) -> Void)?
    public var onPushEntitlementsToGodot: ((String) -> Void)?
    public var onPushCloudSaveToGodot: ((String, String) -> Void)?
    public var onPushLifecycleToGodot: ((String) -> Void)?

    public init(
        authProvider: AuthProvider? = nil,
        entitlementProvider: EntitlementProvider? = nil,
        cloudSaveProvider: CloudSaveProvider? = nil,
        keychain: KeychainStore = .shared
    ) {
        let resolvedAuth = authProvider ?? GameCenterAuthProvider(keychain: keychain)
        let resolvedEntitlement = entitlementProvider ?? StoreKit2EntitlementProvider(keychain: keychain)
        let resolvedCloud = cloudSaveProvider ?? GKSavedGameProvider()

        self.authProvider = resolvedAuth
        self.entitlementProvider = resolvedEntitlement
        self.cloudSaveProvider = resolvedCloud
        self.keychain = keychain
        self.profile = resolvedAuth.currentProfile
        self.entitlements = resolvedEntitlement.currentEntitlements

        resolvedAuth.onProfileChanged = { [weak self] newProfile in
            guard let self else { return }
            self.profile = newProfile
            self.onPushProfileToGodot?(newProfile.toJSONString())
        }

        resolvedEntitlement.onEntitlementsChanged = { [weak self] newState in
            guard let self else { return }
            self.entitlements = newState
            self.onPushEntitlementsToGodot?(newState.toJSONString())
        }
    }

    public func bootServices() {
        authProvider.authenticate()
        Task {
            await entitlementProvider.start()
            self.products = entitlementProvider.availableProducts
            self.entitlements = entitlementProvider.currentEntitlements
            self.onPushEntitlementsToGodot?(self.entitlements.toJSONString())
        }
    }

    public func openPaywall(source: String) {
        paywallSource = source
        isPaywallPresented = true
    }

    public func purchase(sku: String) {
        Task {
            do {
                try await entitlementProvider.purchase(sku: sku)
                statusMessage = nil
            } catch {
                statusMessage = error.localizedDescription
            }
        }
    }

    public func restorePurchases() {
        Task {
            do {
                try await entitlementProvider.restorePurchases()
                statusMessage = "Purchases restored."
            } catch {
                statusMessage = error.localizedDescription
            }
        }
    }

    public func saveSecureKV(key: String, value: String) -> Bool {
        keychain.setString(value, forKey: "levi.kv.\(key)")
    }

    public func loadSecureKV(key: String) -> String {
        keychain.getString(forKey: "levi.kv.\(key)") ?? ""
    }

    public func syncCloudSave(slot: String, jsonText: String) {
        Task {
            do {
                try await cloudSaveProvider.save(slot: slot, jsonText: jsonText)
                if let latest = try await cloudSaveProvider.load(slot: slot) {
                    onPushCloudSaveToGodot?(slot, latest)
                }
            } catch {
                print("[CloudSave] sync error for \(slot): \(error.localizedDescription)")
            }
        }
    }

    public func triggerHaptic(style: String) {
        #if canImport(UIKit)
        let feedbackStyle: UIImpactFeedbackGenerator.FeedbackStyle
        switch style {
        case "light": feedbackStyle = .light
        case "heavy": feedbackStyle = .heavy
        case "rigid": feedbackStyle = .rigid
        case "soft": feedbackStyle = .soft
        default: feedbackStyle = .medium
        }
        let generator = UIImpactFeedbackGenerator(style: feedbackStyle)
        generator.impactOccurred()
        #endif
    }

    public func notifyLifecycle(_ state: String) {
        onPushLifecycleToGodot?(state)
    }
}
