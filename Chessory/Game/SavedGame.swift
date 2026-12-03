import ChessnutProtocol
import ChessRules
import Foundation
import SwiftData

@Model
final class SavedGame {
    var id = UUID()
    var date = Date.now
    var moves: [String] = []
    var pgn = ""
    var isTimeForfeit = false
    var isImported = false
    private var resultValue = GameResult.ongoing.rawValue
    private var timeControlValue: String?
    private var clockSeconds: [Double] = []
    var reviewData: Data?
    var playersData: Data?

    init(id: UUID) {
        self.id = id
    }

    convenience init(_ pgn: PGNGame) {
        self.init(id: UUID())
        isImported = true
        date = pgn.tags.start ?? .now
        moves = pgn.game.sanMoves
        result = pgn.result
        isTimeForfeit = pgn.tags.termination == "time forfeit"
        timeControl = pgn.tags.timeControl.flatMap(TimeControl.init(rawValue:))
        clocks = pgn.clocks
        self.pgn = pgn.game.pgn(tags: pgn.tags, result: pgn.result, clocks: pgn.clocks)
    }

    var result: GameResult {
        get { GameResult(rawValue: resultValue) ?? .ongoing }
        set { resultValue = newValue.rawValue }
    }

    var timeControl: TimeControl? {
        get { timeControlValue.flatMap(TimeControl.init(rawValue:)) }
        set { timeControlValue = newValue?.rawValue }
    }

    var clocks: [Duration] {
        get { clockSeconds.map { .seconds($0) } }
        set { clockSeconds = newValue.map { $0 / .seconds(1) } }
    }

    var review: GameReview? {
        get {
            guard let reviewData, let review = try? JSONDecoder().decode(GameReview.self, from: reviewData), review.version == GameReview.currentVersion else { return nil }
            return review
        }
        set { reviewData = newValue.flatMap { try? JSONEncoder().encode($0) } }
    }

    var players: GamePlayers {
        get { playersData.flatMap { try? JSONDecoder().decode(GamePlayers.self, from: $0) } ?? GamePlayers() }
        set { playersData = newValue.isEmpty && playersData == nil ? nil : try? JSONEncoder().encode(newValue) }
    }

    func assign(_ player: Player?, to side: PieceColor) {
        players[side] = player
        guard let parsed = PGNGame.all(in: pgn).first else { return }
        var tags = parsed.tags
        if side == .white {
            tags.white = player?.name ?? "?"
        } else {
            tags.black = player?.name ?? "?"
        }
        pgn = parsed.game.pgn(tags: tags, result: parsed.result, clocks: parsed.clocks)
    }

    func ending(in replay: Game) -> String? {
        if result == .ongoing { return "Unfinished" }
        if isTimeForfeit { return "Time out" }
        if replay.result == result {
            return result == .draw ? "Stalemate" : "Checkmate"
        }
        guard !isImported else { return nil }
        return result == .draw ? "Draw agreed" : "Resignation"
    }

    func remaining(for side: PieceColor, at ply: Int) -> Duration? {
        let clocks = clocks
        let index = clocks.indices.prefix(ply).last { $0.isMultiple(of: 2) == (side == .white) }
        return index.map { clocks[$0] } ?? timeControl?.base
    }

    var hasReview: Bool {
        reviewData != nil
    }

    var moveCount: Int {
        (moves.count + 1) / 2
    }

    var title: String {
        switch result {
        case .whiteWins: title(won: .white)
        case .blackWins: title(won: .black)
        case .draw: "Draw"
        case .ongoing: "Unfinished"
        }
    }

    func title(for me: Player?) -> String {
        let players = players
        guard let me, let side = [PieceColor.white, .black].first(where: { players[$0]?.id == me.id }) else {
            return title
        }
        let opponent = players.name(of: side.opponent)
        switch result.winner {
        case side: return "Won vs \(opponent)"
        case side.opponent: return "Lost vs \(opponent)"
        default: return result == .draw ? "Draw vs \(opponent)" : "Unfinished vs \(opponent)"
        }
    }

    private func title(won side: PieceColor) -> String {
        let name = players.name(of: side)
        return isTimeForfeit ? "\(name) won on time" : "\(name) won"
    }
}
