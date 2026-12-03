import ChessnutProtocol
import ChessRules
import CloudKit
import Foundation
import Observation

@Observable
final class LiveGameFeed {
    private static let firstReviewDelay = Duration.seconds(5)

    private(set) var snapshot: LiveSnapshot
    private(set) var game: Game
    private(set) var isClosed = false
    private(set) var isStale: Bool
    private(set) var finishedGame: SavedGame?
    @ObservationIgnored private var reviewDelay = LiveGameFeed.firstReviewDelay
    @ObservationIgnored private var nextReviewCheck = ContinuousClock.now

    init(snapshot: LiveSnapshot) {
        self.snapshot = snapshot
        game = Game(san: snapshot.moves)
        isStale = snapshot.isStale(at: .now)
    }

    var isOver: Bool {
        isClosed || snapshot.result != .ongoing
    }

    var isLive: Bool {
        !snapshot.isIdle && !isOver && !isStale
    }

    var ending: String {
        let players = snapshot.players
        guard let winner = snapshot.result.winner else {
            guard snapshot.result == .draw else { return "Game ended" }
            return game.result == .draw ? "Stalemate" : "Draw agreed"
        }
        let name = players.name(of: winner)
        if game.result == snapshot.result {
            return "Checkmate, \(name) wins"
        }
        if snapshot.timeControl != nil, snapshot.remaining(for: winner.opponent, at: snapshot.updatedAt) == .zero {
            return "\(name) wins on time"
        }
        return "\(players.name(of: winner.opponent)) resigned, \(name) wins"
    }

    private var database: CKDatabase {
        CKContainer.default().publicCloudDatabase
    }

    func follow() async {
        while !Task.isCancelled {
            if let latest = await fetchLatest() {
                apply(latest)
            }
            isStale = !isOver && snapshot.isStale(at: .now)
            if isOver, !snapshot.isIdle, finishedGame == nil, ContinuousClock.now >= nextReviewCheck {
                finishedGame = await fetchFinishedGame()
                nextReviewCheck = ContinuousClock.now + reviewDelay
                reviewDelay = min(reviewDelay * 2, .seconds(60))
            }
            try? await Task.sleep(for: .seconds(isLive ? 2 : 5))
        }
    }

    private func apply(_ latest: LiveSnapshot) {
        if latest.isIdle, !snapshot.isIdle {
            isClosed = true
            return
        }
        if latest.gameID != snapshot.gameID {
            finishedGame = nil
            reviewDelay = Self.firstReviewDelay
            nextReviewCheck = ContinuousClock.now
        }
        isClosed = false
        if latest.moves != snapshot.moves {
            game = Game(san: latest.moves)
        }
        snapshot = latest
    }

    private func fetchLatest() async -> LiveSnapshot? {
        #if targetEnvironment(simulator)
        if snapshot.playerID == LiveSnapshot.samplePlayerID {
            return .sample()
        }
        #endif
        do {
            return LiveSnapshot(record: try await database.record(for: CKRecord.ID(livePlayer: snapshot.playerID)))
        } catch let error as CKError where error.code == .unknownItem {
            return snapshot.idle
        } catch {
            return nil
        }
    }

    private func fetchFinishedGame() async -> SavedGame? {
        let record = try? await database.record(for: CKRecord.ID(game: snapshot.gameID))
        return record.flatMap(FriendGame.init(record:))?.game
    }
}
