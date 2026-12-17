import Foundation
import SwiftGodot

/// Singleton exposed to GDScript (`Engine.get_singleton("NativeBridge")`).
/// Method and signal names match `addons/proto_kit/native_host.gd` 1:1.
@Godot
public final class NativeBridge: Object {
    public static let shared = NativeBridge()

    @Signal var profileUpdated: SignalWithArguments<String>
    @Signal var entitlementsUpdated: SignalWithArguments<String>
    @Signal var cloudSaveResolved: SignalWithArguments<String, String>
    @Signal var appLifecycle: SignalWithArguments<String>

    private let keychain = KeychainStore.shared
    private var cachedProfileJSON: String = "{\"player_id\":\"local_guest\",\"display_name\":\"Scout Guest\",\"is_authenticated\":false,\"source\":\"guest\"}"
    private var cachedEntitlementsJSON: String = "{\"is_vip\":false,\"expires_at\":0,\"unlocked_skus\":[]}"

    public func bind(to coordinator: HostCoordinator) {
        Task { @MainActor in
            self.cachedProfileJSON = coordinator.profile.toJSONString()
            self.cachedEntitlementsJSON = coordinator.entitlements.toJSONString()

            coordinator.onPushProfileToGodot = { [weak self] json in
                guard let self else { return }
                self.cachedProfileJSON = json
                self.emit(signal: NativeBridge.profileUpdated, json)
            }
            coordinator.onPushEntitlementsToGodot = { [weak self] json in
                guard let self else { return }
                self.cachedEntitlementsJSON = json
                self.emit(signal: NativeBridge.entitlementsUpdated, json)
            }
            coordinator.onPushCloudSaveToGodot = { [weak self] slot, json in
                self?.emit(signal: NativeBridge.cloudSaveResolved, slot, json)
            }
            coordinator.onPushLifecycleToGodot = { [weak self] state in
                self?.emit(signal: NativeBridge.appLifecycle, state)
            }
        }
    }

    @Callable
    public func get_player_profile() -> String {
        cachedProfileJSON
    }

    @Callable
    public func get_entitlements() -> String {
        cachedEntitlementsJSON
    }

    @Callable
    public func open_paywall(source: String) {
        Task { @MainActor in
            HostCoordinator.shared.openPaywall(source: source)
        }
    }

    @Callable
    public func purchase(sku: String) {
        Task { @MainActor in
            HostCoordinator.shared.purchase(sku: sku)
        }
    }

    @Callable
    public func restore_purchases() {
        Task { @MainActor in
            HostCoordinator.shared.restorePurchases()
        }
    }

    @Callable
    public func save_secure_kv(key: String, value: String) -> Bool {
        keychain.setString(value, forKey: "levi.kv.\(key)")
    }

    @Callable
    public func load_secure_kv(key: String) -> String {
        keychain.getString(forKey: "levi.kv.\(key)") ?? ""
    }

    @Callable
    public func sync_cloud_save(slot: String, jsonText: String) {
        Task { @MainActor in
            HostCoordinator.shared.syncCloudSave(slot: slot, jsonText: jsonText)
        }
    }

    @Callable
    public func trigger_haptic(style: String) {
        Task { @MainActor in
            HostCoordinator.shared.triggerHaptic(style: style)
        }
    }
}
