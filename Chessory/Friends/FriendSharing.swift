import CloudKit
import GameKit
import UIKit

@Observable
final class FriendSharing {
    enum Status {
        case signingIn, signedIn, signedOut
    }

    enum FriendsError: Error {
        case accessDenied
    }

    private(set) var status = Status.signingIn
    private var publishedReviewVersions: [UUID: Int]?

    private var database: CKDatabase {
        CKContainer.default().publicCloudDatabase
    }

    func signIn() {
        GKLocalPlayer.local.authenticateHandler = { [weak self] viewController, _ in
            if let viewController {
                UIApplication.shared.rootViewController?.present(viewController, animated: true)
            }
            self?.publishedReviewVersions = nil
            self?.status = GKLocalPlayer.local.isAuthenticated ? .signedIn : .signedOut
        }
    }

    func publish(_ games: [SavedGame]) async {
        guard status == .signedIn, !games.isEmpty else { return }
        if publishedReviewVersions == nil {
            publishedReviewVersions = try? await loadPublishedReviewVersions()
        }
        guard let published = publishedReviewVersions else { return }
        let pending = games.filter { game in
            guard let version = published[game.id] else { return true }
            return version != GameReview.currentVersion && game.review != nil
        }
        guard !pending.isEmpty else { return }
        let records = pending.map { CKRecord(sharing: $0, by: GKLocalPlayer.local) }
        guard let saved = try? await database.modifyRecords(saving: records, deleting: [], savePolicy: .allKeys).saveResults else { return }
        for game in pending where (try? saved[CKRecord.ID(game: game.id)]?.get()) != nil {
            publishedReviewVersions?[game.id] = game.review?.version ?? 0
        }
    }

    func unpublish(_ id: UUID) async {
        publishedReviewVersions?[id] = nil
        _ = try? await database.deleteRecord(withID: CKRecord.ID(game: id))
    }

    private func loadPublishedReviewVersions() async throws -> [UUID: Int] {
        let query = CKQuery(recordType: FriendGame.recordType, predicate: NSPredicate(format: "playerID == %@", GKLocalPlayer.local.gamePlayerID))
        var page = try await database.records(matching: query, desiredKeys: ["reviewVersion"])
        var results = page.matchResults
        while let cursor = page.queryCursor {
            page = try await database.records(continuingMatchFrom: cursor, desiredKeys: ["reviewVersion"])
            results += page.matchResults
        }
        return Dictionary(uniqueKeysWithValues: results.compactMap { id, result in
            UUID(uuidString: id.recordName).map { ($0, (try? result.get())?["reviewVersion"] as? Int ?? 0) }
        })
    }

    func friendGames() async throws -> [FriendGame] {
        let player = GKLocalPlayer.local
        let access = try await player.loadFriendsAuthorizationStatus()
        guard access != .denied, access != .restricted else { throw FriendsError.accessDenied }
        let ids = try await player.loadFriends().map(\.gamePlayerID)
        guard !ids.isEmpty else { return [] }
        let query = CKQuery(recordType: FriendGame.recordType, predicate: NSPredicate(format: "playerID IN %@", ids))
        query.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
        let results = try await database.records(matching: query, resultsLimit: 100).matchResults
        return results.compactMap { try? FriendGame(record: $0.1.get()) }
    }
}

private extension UIApplication {
    var rootViewController: UIViewController? {
        connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first?.rootViewController
    }
}
