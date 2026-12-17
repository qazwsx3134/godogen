import Foundation
import GameKit
#if canImport(UIKit)
import UIKit
#endif

public struct PlayerProfile: Codable, Equatable, Sendable {
    public let playerId: String
    public let displayName: String
    public let isAuthenticated: Bool
    public let source: String // "game_center" | "guest" | "custom_backend"

    enum CodingKeys: String, CodingKey {
        case playerId = "player_id"
        case displayName = "display_name"
        case isAuthenticated = "is_authenticated"
        case source
    }

    public func toJSONString() -> String {
        let encoder = JSONEncoder()
        guard let data = try? encoder.encode(self),
              let text = String(data: data, encoding: .utf8)
        else {
            return "{}"
        }
        return text
    }
}

/// Phase 1 uses GameCenterAuthProvider; Phase 2 swaps in CustomBackendAuthProvider without changing Godot code.
@MainActor
public protocol AuthProvider: AnyObject {
    var currentProfile: PlayerProfile { get }
    var onProfileChanged: ((PlayerProfile) -> Void)? { get set }
    func authenticate()
}

@MainActor
public final class GameCenterAuthProvider: AuthProvider {
    private static let guestIdKey = "levi.auth.guest_uuid"

    public private(set) var currentProfile: PlayerProfile
    public var onProfileChanged: ((PlayerProfile) -> Void)?

    private let keychain: KeychainStore

    public init(keychain: KeychainStore = .shared) {
        self.keychain = keychain
        let guestId = Self.loadOrCreateGuestId(keychain: keychain)
        self.currentProfile = PlayerProfile(
            playerId: guestId,
            displayName: "Scout Guest",
            isAuthenticated: false,
            source: "guest"
        )
    }

    public func authenticate() {
        let localPlayer = GKLocalPlayer.local
        localPlayer.authenticateHandler = { [weak self] viewController, error in
            Task { @MainActor in
                guard let self else { return }
                if let vc = viewController {
                    self.presentGameCenterLogin(vc)
                    return
                }
                if localPlayer.isAuthenticated {
                    let stableId = !localPlayer.teamPlayerID.isEmpty
                        ? localPlayer.teamPlayerID
                        : localPlayer.gamePlayerID
                    self.updateProfile(PlayerProfile(
                        playerId: stableId,
                        displayName: localPlayer.displayName,
                        isAuthenticated: true,
                        source: "game_center"
                    ))
                } else {
                    if let error {
                        print("[Auth] Game Center unavailable, staying in guest mode: \(error.localizedDescription)")
                    }
                    self.onProfileChanged?(self.currentProfile)
                }
            }
        }
    }

    private func updateProfile(_ profile: PlayerProfile) {
        currentProfile = profile
        onProfileChanged?(profile)
    }

    private func presentGameCenterLogin(_ viewController: UIViewController) {
        #if canImport(UIKit)
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
        else { return }
        rootVC.present(viewController, animated: true)
        #endif
    }

    private static func loadOrCreateGuestId(keychain: KeychainStore) -> String {
        if let existing = keychain.getString(forKey: guestIdKey), !existing.isEmpty {
            return existing
        }
        let generated = "guest_\(UUID().uuidString.lowercased())"
        keychain.setString(generated, forKey: guestIdKey)
        return generated
    }
}
