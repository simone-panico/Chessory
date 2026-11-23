import ChessnutProtocol
import ChessRules
import CloudKit
import Foundation

nonisolated struct LiveSnapshot: Hashable, Identifiable, Sendable {
    static let recordType = "LiveGame"
    static let staleInterval: TimeInterval = 180

    var id: String { playerID }

    let playerID: String
    let playerName: String
    let gameID: UUID
    let moves: [String]
    let players: GamePlayers
    let timeControl: TimeControl?
    let white: Duration
    let black: Duration
    let running: PieceColor?
    let result: GameResult
    let updatedAt: Date

    var isIdle: Bool {
        moves.isEmpty && timeControl == nil && result == .ongoing
    }

    var idle: LiveSnapshot {
        LiveSnapshot(
            playerID: playerID,
            playerName: playerName,
            gameID: gameID,
            moves: [],
            players: GamePlayers(),
            timeControl: nil,
            white: .zero,
            black: .zero,
            running: nil,
            result: .ongoing,
            updatedAt: .now
        )
    }

    var title: String {
        players.isEmpty ? "\(playerName) is playing" : "\(players.name(of: .white)) vs \(players.name(of: .black))"
    }

    var moveNumber: Int {
        max(1, (moves.count + 1) / 2)
    }

    var lastMove: String? {
        guard let san = moves.last else { return nil }
        let index = moves.count - 1
        return index.isMultiple(of: 2) ? "\(index / 2 + 1). \(san)" : "\(index / 2 + 1)... \(san)"
    }

    func isStale(at date: Date) -> Bool {
        date.timeIntervalSince(updatedAt) > Self.staleInterval
    }

    func isLive(at date: Date) -> Bool {
        !isIdle && result == .ongoing && !isStale(at: date)
    }

    func remaining(for side: PieceColor, at date: Date) -> Duration {
        let stored = side == .white ? white : black
        guard running == side else { return stored }
        return max(.zero, stored - .seconds(date.timeIntervalSince(updatedAt)))
    }
}

extension LiveSnapshot {
    init?(record: CKRecord) {
        guard let playerID = record["playerID"] as? String,
              let gameID = (record["gameID"] as? String).flatMap(UUID.init(uuidString:)),
              let result = (record["result"] as? String).flatMap(GameResult.init(rawValue:)),
              let updatedAt = record["updatedAt"] as? Date
        else { return nil }
        self.init(
            playerID: playerID,
            playerName: record["playerName"] as? String ?? "",
            gameID: gameID,
            moves: (record["moves"] as? String)?.split(separator: " ").map(String.init) ?? [],
            players: (record["players"] as? Data).flatMap { try? JSONDecoder().decode(GamePlayers.self, from: $0) } ?? GamePlayers(),
            timeControl: (record["timeControl"] as? String).flatMap(TimeControl.init(rawValue:)),
            white: .seconds(record["whiteClock"] as? Double ?? 0),
            black: .seconds(record["blackClock"] as? Double ?? 0),
            running: Self.color(record["running"] as? String),
            result: result,
            updatedAt: updatedAt
        )
    }

    func write(to record: CKRecord) {
        record["playerID"] = playerID
        record["playerName"] = playerName
        record["gameID"] = gameID.uuidString
        record["moves"] = moves.joined(separator: " ")
        record["players"] = try? JSONEncoder().encode(players)
        record["timeControl"] = timeControl?.rawValue ?? ""
        record["whiteClock"] = white.timeInterval
        record["blackClock"] = black.timeInterval
        record["running"] = running.map { $0 == .white ? "white" : "black" } ?? ""
        record["result"] = result.rawValue
        record["updatedAt"] = updatedAt
    }

    private static func color(_ code: String?) -> PieceColor? {
        switch code {
        case "white": .white
        case "black": .black
        default: nil
        }
    }
}

extension CKRecord.ID {
    convenience init(livePlayer playerID: String) {
        self.init(recordName: "live-\(playerID)")
    }
}

private extension Duration {
    var timeInterval: TimeInterval {
        Double(components.seconds) + Double(components.attoseconds) / 1e18
    }
}
