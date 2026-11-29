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

    private static let batchSize = 100
    private static let pendingDeletionsKey = "pendingSharedGameDeletions"
    private static let pendingUpdatesKey = "pendingSharedGameUpdates"

    private(set) var status = Status.signingIn
    private(set) var me: Player?
    private(set) var liveGames: [LiveSnapshot] = []
    private var friendIDs: [String]?
    private var publishedReviewVersions: [UUID: Int]?
    @ObservationIgnored private var republishing: Task<Void, Never>?

    private var database: CKDatabase {
        CKContainer.default().publicCloudDatabase
    }

    private var sharesGames: Bool {
        UserDefaults.standard.object(forKey: SettingsKey.shareGames) as? Bool ?? true
    }

    private var pendingDeletions: Set<UUID> {
        get { Self.storedIDs(forKey: Self.pendingDeletionsKey) }
        set { Self.store(newValue, forKey: Self.pendingDeletionsKey) }
    }

    private var pendingUpdates: Set<UUID> {
        get { Self.storedIDs(forKey: Self.pendingUpdatesKey) }
        set { Self.store(newValue, forKey: Self.pendingUpdatesKey) }
    }

    private static func storedIDs(forKey key: String) -> Set<UUID> {
        Set((UserDefaults.standard.stringArray(forKey: key) ?? []).compactMap(UUID.init(uuidString:)))
    }

    private static func store(_ ids: Set<UUID>, forKey key: String) {
        UserDefaults.standard.set(ids.map(\.uuidString), forKey: key)
    }

    func signIn() {
        loadMe()
        GKLocalPlayer.local.authenticateHandler = { [weak self] viewController, _ in
            if let viewController {
                UIApplication.shared.rootViewController?.present(viewController, animated: true)
            }
            self?.publishedReviewVersions = nil
            self?.friendIDs = nil
            self?.status = GKLocalPlayer.local.isAuthenticated ? .signedIn : .signedOut
            self?.loadMe()
        }
    }

    private func loadMe() {
        #if targetEnvironment(simulator)
        if status != .signedIn {
            me = .sampleMe
            return
        }
        #endif
        guard status == .signedIn else {
            me = nil
            return
        }
        Task {
            me = await Player(GKLocalPlayer.local)
        }
    }

    func sync(_ games: [SavedGame]) async {
        await deletePending()
        guard status == .signedIn, sharesGames, !games.isEmpty else { return }
        if publishedReviewVersions == nil {
            publishedReviewVersions = try? await loadPublishedReviewVersions()
        }
        guard let published = publishedReviewVersions else { return }
        let updates = pendingUpdates
        let pending = games.filter { game in
            guard let version = published[game.id], !updates.contains(game.id) else { return true }
            return version != GameReview.currentVersion && game.review != nil
        }
        for batch in pending.chunked(into: Self.batchSize) {
            let records = batch.map { CKRecord(sharing: $0, by: GKLocalPlayer.local) }
            guard let saved = try? await database.modifyRecords(saving: records, deleting: [], savePolicy: .allKeys).saveResults else { return }
            for game in batch where (try? saved[CKRecord.ID(game: game.id)]?.get()) != nil {
                publishedReviewVersions?[game.id] = game.review?.version ?? 0
                pendingUpdates.remove(game.id)
            }
        }
    }

    func republish(_ game: SavedGame) async {
        pendingUpdates.insert(game.id)
        let previous = republishing
        let upload = Task {
            await previous?.value
            pendingUpdates.insert(game.id)
            await sync([game])
        }
        republishing = upload
        await upload.value
    }

    func unpublishAll() async {
        await deletePending()
        guard status == .signedIn else { return }
        if publishedReviewVersions == nil {
            publishedReviewVersions = try? await loadPublishedReviewVersions()
        }
        guard let published = publishedReviewVersions, !published.isEmpty else { return }
        pendingDeletions.formUnion(published.keys)
        publishedReviewVersions = [:]
        await deletePending()
    }

    func unpublish(_ id: UUID) async {
        publishedReviewVersions?[id] = nil
        pendingUpdates.remove(id)
        pendingDeletions.insert(id)
        await deletePending()
    }

    private func deletePending() async {
        for batch in Array(pendingDeletions).chunked(into: Self.batchSize) {
            guard let results = try? await database.modifyRecords(saving: [], deleting: batch.map { CKRecord.ID(game: $0) }).deleteResults else { return }
            for id in batch where Self.isGone(results[CKRecord.ID(game: id)]) {
                pendingDeletions.remove(id)
            }
        }
    }

    private static func isGone(_ result: Result<Void, any Error>?) -> Bool {
        switch result {
        case .success: true
        case .failure(let error): (error as? CKError)?.code == .unknownItem
        case nil: false
        }
    }

    private func loadPublishedReviewVersions() async throws -> [UUID: Int] {
        let predicate = NSPredicate(format: "%K == %@", FriendGame.Field.playerID, GKLocalPlayer.local.gamePlayerID)
        let query = CKQuery(recordType: FriendGame.recordType, predicate: predicate)
        let records = try await fetchRecords(matching: query, desiredKeys: [FriendGame.Field.reviewVersion])
        return Dictionary(uniqueKeysWithValues: records.compactMap { record in
            UUID(uuidString: record.recordID.recordName).map { ($0, record[FriendGame.Field.reviewVersion] as? Int ?? 0) }
        })
    }

    private func fetchRecords(matching query: CKQuery, desiredKeys: [CKRecord.FieldKey]? = nil, limit: Int? = nil) async throws -> [CKRecord] {
        let pageSize = limit ?? CKQueryOperation.maximumResults
        var page = try await database.records(matching: query, desiredKeys: desiredKeys, resultsLimit: pageSize)
        var records = page.matchResults.compactMap { try? $0.1.get() }
        while let cursor = page.queryCursor, records.count < (limit ?? .max) {
            page = try await database.records(continuingMatchFrom: cursor, desiredKeys: desiredKeys, resultsLimit: pageSize)
            records += page.matchResults.compactMap { try? $0.1.get() }
        }
        return limit.map { Array(records.prefix($0)) } ?? records
    }

    private func loadFriends() async throws -> [GKPlayer] {
        let player = GKLocalPlayer.local
        let access = try await player.loadFriendsAuthorizationStatus()
        guard access != .denied, access != .restricted else { throw FriendsError.accessDenied }
        let friends = try await player.loadFriends()
        friendIDs = friends.map(\.gamePlayerID)
        return friends
    }

    func friends() async throws -> [Player] {
        #if targetEnvironment(simulator)
        if status != .signedIn {
            return Player.sampleFriends
        }
        #endif
        guard status == .signedIn else { return [] }
        let friends = try await loadFriends()
        let players = await withTaskGroup(of: Player.self) { group in
            for friend in friends {
                group.addImmediateTask {
                    await Player(friend)
                }
            }
            var players: [Player] = []
            for await player in group {
                players.append(player)
            }
            return players
        }
        return players.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    func friendGames() async throws -> [FriendGame] {
        let ids = try await loadFriends().map(\.gamePlayerID)
        guard !ids.isEmpty else { return [] }
        let query = CKQuery(recordType: FriendGame.recordType, predicate: NSPredicate(format: "%K IN %@", FriendGame.Field.playerID, ids))
        query.sortDescriptors = [NSSortDescriptor(key: FriendGame.Field.date, ascending: false)]
        return try await fetchRecords(matching: query, limit: 100).compactMap(FriendGame.init(record:))
    }

    func refreshLiveGames() async {
        if let loaded = try? await fetchLiveGames() {
            liveGames = loaded
        } else {
            liveGames.removeAll { !$0.isLive(at: .now) }
        }
    }

    private func fetchLiveGames() async throws -> [LiveSnapshot] {
        #if targetEnvironment(simulator)
        if status != .signedIn {
            return [LiveSnapshot.sample()].filter { $0.isLive(at: .now) }
        }
        #endif
        guard status == .signedIn else { return [] }
        var ids = friendIDs
        if ids == nil {
            ids = try await loadFriends().map(\.gamePlayerID)
        }
        guard var ids else { return [] }
        if !UserDefaults.standard.bool(forKey: SettingsKey.liveOnAir) {
            ids.append(GKLocalPlayer.local.gamePlayerID)
        }
        guard !ids.isEmpty else { return [] }
        let now = Date.now
        return try await database.records(for: ids.map(CKRecord.ID.init(livePlayer:))).values
            .compactMap { try? $0.get() }
            .compactMap(LiveSnapshot.init(record:))
            .filter { $0.isLive(at: now) }
            .sorted { $0.updatedAt > $1.updatedAt }
    }
}

private extension UIApplication {
    var rootViewController: UIViewController? {
        connectedScenes.compactMap { ($0 as? UIWindowScene)?.keyWindow }.first?.rootViewController
    }
}

private extension Array {
    func chunked(into size: Int) -> [[Element]] {
        stride(from: 0, to: count, by: size).map { Array(self[$0 ..< Swift.min($0 + size, count)]) }
    }
}
