import ChessRules
import CloudKit
import Foundation
import GameKit

struct FriendGame: Identifiable {
    static let recordType = "SharedGame"

    enum Field {
        static let playerID = "playerID"
        static let playerName = "playerName"
        static let date = "date"
        static let pgn = "pgn"
        static let players = "players"
        static let review = "review"
        static let reviewVersion = "reviewVersion"
    }

    let playerName: String
    let game: SavedGame

    var id: UUID { game.id }

    init?(record: CKRecord) {
        guard let pgn = record[Field.pgn] as? String, let parsed = PGNGame.all(in: pgn).first else { return nil }
        game = SavedGame(parsed)
        game.id = UUID(uuidString: record.recordID.recordName) ?? game.id
        game.isImported = false
        game.date = record[Field.date] as? Date ?? game.date
        game.reviewData = record[Field.review] as? Data
        game.playersData = record[Field.players] as? Data
        playerName = record[Field.playerName] as? String ?? ""
    }
}

extension CKRecord {
    convenience init(sharing game: SavedGame, by player: GKPlayer) {
        self.init(recordType: FriendGame.recordType, recordID: ID(game: game.id))
        self[FriendGame.Field.playerID] = player.gamePlayerID
        self[FriendGame.Field.playerName] = player.displayName
        self[FriendGame.Field.date] = game.date
        self[FriendGame.Field.pgn] = game.pgn
        if let players = game.playersData {
            self[FriendGame.Field.players] = players
        }
        if let review = game.review {
            self[FriendGame.Field.review] = game.reviewData
            self[FriendGame.Field.reviewVersion] = review.version
        }
    }
}

extension CKRecord.ID {
    convenience init(game id: UUID) {
        self.init(recordName: id.uuidString)
    }
}
