import Foundation
import GameKit

@MainActor
public protocol CloudSaveProvider: AnyObject {
    func save(slot: String, jsonText: String) async throws
    func load(slot: String) async throws -> String?
}

/// Phase 1 zero-backend cloud save backup via Apple Game Center GKSavedGame (iCloud Drive).
@MainActor
public final class GKSavedGameProvider: CloudSaveProvider {
    public init() {}

    public func save(slot: String, jsonText: String) async throws {
        guard GKLocalPlayer.local.isAuthenticated else { return }
        guard let data = jsonText.data(using: .utf8) else { return }
        _ = try await GKLocalPlayer.local.saveGameData(data, withName: slot)
    }

    public func load(slot: String) async throws -> String? {
        guard GKLocalPlayer.local.isAuthenticated else { return nil }
        let savedGames = try await GKLocalPlayer.local.fetchSavedGames()
        guard let latest = savedGames
            .filter({ $0.name == slot })
            .sorted(by: { ($0.modificationDate ?? .distantPast) > ($1.modificationDate ?? .distantPast) })
            .first
        else {
            return nil
        }
        let data = try await latest.loadData()
        return String(data: data, encoding: .utf8)
    }
}
