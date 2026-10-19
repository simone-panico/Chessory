import ChessRules
import CloudKit
import Foundation
import GameKit

struct FriendGame: Identifiable {
    static let recordType = "SharedGame"

    let playerName: String
    let game: SavedGame

    var id: UUID { game.id }

    init?(record: CKRecord) {
        guard let pgn = record["pgn"] as? String, let parsed = PGNGame.all(in: pgn).first else { return nil }
        game = SavedGame(parsed)
        game.id = UUID(uuidString: record.recordID.recordName) ?? game.id
        game.isImported = false
        game.date = record["date"] as? Date ?? game.date
        game.review = (record["review"] as? Data).flatMap { try? JSONDecoder().decode(GameReview.self, from: $0) }
        playerName = record["playerName"] as? String ?? ""
    }
}

extension CKRecord {
    convenience init(sharing game: SavedGame, by player: GKPlayer) {
        self.init(recordType: FriendGame.recordType, recordID: ID(game: game.id))
        self["playerID"] = player.gamePlayerID
        self["playerName"] = player.displayName
        self["date"] = game.date
        self["pgn"] = game.pgn
        if let review = game.review {
            self["review"] = try? JSONEncoder().encode(review)
            self["reviewVersion"] = review.version
        }
    }
}

extension CKRecord.ID {
    convenience init(game id: UUID) {
        self.init(recordName: id.uuidString)
    }
}
