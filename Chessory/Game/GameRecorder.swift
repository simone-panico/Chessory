import ChessRules
import ChessnutKit
import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class GameRecorder {
    enum PressBlock {
        case noMove, boardMismatch

        var hint: String {
            switch self {
            case .noMove: "Make your move first"
            case .boardMismatch: "Board doesn't match the game"
            }
        }
    }

    private enum Ending {
        case resigned(PieceColor)
        case drawAgreed
    }

    private(set) var game = Game()
    private(set) var clocks: [Duration] = []
    let clock = ChessClock()
    var mode = PlayMode.board
    var tags = PGNTags(event: "Casual game")
    var topPlayer: Player?
    var bottomPlayer: Player?
    private(set) var boardPosition: Position?
    @ObservationIgnored private var id = UUID()
    @ObservationIgnored private var isSaved = false
    private var ending: Ending?

    init() {
        stamp()
    }

    var sanMoves: [String] { game.sanMoves }
    var isEmpty: Bool { game.plies.isEmpty && clock.phase == .idle }
    var isBoardMissing: Bool { mode == .board && boardPosition == nil }
    private var isTimed: Bool { clock.phase != .idle }

    var result: GameResult {
        if let loser = clock.flagged {
            return loser == .white ? .blackWins : .whiteWins
        }
        switch ending {
        case .resigned(let side): return side == .white ? .blackWins : .whiteWins
        case .drawAgreed: return .draw
        case nil: return game.result
        }
    }

    var isOver: Bool { result != .ongoing }

    var players: GamePlayers {
        var players = GamePlayers()
        players[clock.topSide] = topPlayer
        players[clock.topSide.opponent] = bottomPlayer
        return players
    }

    var summary: String? {
        let players = players
        if let loser = clock.flagged {
            return "\(players.name(of: loser.opponent)) wins on time"
        }
        switch ending {
        case .resigned(let side): return "\(players.name(of: side)) resigned, \(players.name(of: side.opponent)) wins"
        case .drawAgreed: return "Draw agreed"
        case nil: break
        }
        switch game.result {
        case .whiteWins: return "Checkmate, \(players.name(of: .white)) wins"
        case .blackWins: return "Checkmate, \(players.name(of: .black)) wins"
        case .draw: return "Stalemate"
        case .ongoing: return nil
        }
    }

    var pgn: String {
        var tags = tags
        let players = players
        tags.white = players.white?.name ?? tags.white
        tags.black = players.black?.name ?? tags.black
        if isTimed {
            tags.timeControl = clock.timeControl.rawValue
        }
        if clock.flagged != nil {
            tags.termination = "time forfeit"
        }
        return game.pgn(tags: tags, result: result, clocks: isTimed ? clocks : [])
    }

    func observe(_ position: Position?) {
        boardPosition = position
        guard mode == .board, let position else { return }
        guard !isOver else {
            if position == game.start.position {
                reset()
            }
            return
        }
        var next = game
        let played = next.observe(position) != nil
        if played, !mayMove(next.state.sideToMove.opponent) { return }
        game = next
        clocks.removeSubrange((game.plies.count - (played ? 1 : 0))...)
        if played {
            clocks.append(clock.remaining(for: game.state.sideToMove.opponent))
            evaluateInBackground()
        }
        if isOver {
            clock.pause()
        }
    }

    private func evaluateInBackground() {
        let positions = [game.start, game.state]
        Task {
            for position in positions {
                await EngineService.shared.evaluate(position)
            }
        }
    }

    func resign(_ side: PieceColor) {
        ending = .resigned(side)
        clock.pause()
    }

    func agreeDraw() {
        ending = .drawAgreed
        clock.pause()
    }

    @discardableResult
    func startClock() -> PressBlock? {
        guard clock.phase == .idle else { return nil }
        if let block = pressBlock(for: game.state.sideToMove.opponent) {
            return block
        }
        clock.start(game.state.sideToMove)
        return nil
    }

    @discardableResult
    func tap(_ side: PieceColor) -> PressBlock? {
        if clock.phase == .idle {
            let mover = game.state.sideToMove
            if let block = startClock() {
                return block
            }
            if side == mover {
                clock.swapSides()
            }
            return nil
        }
        guard clock.phase == .running(side) else { return nil }
        if let block = pressBlock(for: side) {
            return block
        }
        clock.tap(side)
        if game.state.sideToMove == side.opponent, !clocks.isEmpty {
            clocks[clocks.count - 1] = clock.remaining(for: side)
        }
        observe(boardPosition)
        return nil
    }

    private func pressBlock(for side: PieceColor) -> PressBlock? {
        guard mode == .board, let boardPosition else { return nil }
        let state = game.state
        if boardPosition == state.position {
            return clock.isRunning && state.sideToMove == side ? .noMove : nil
        }
        let isEarlyReply = clock.isRunning && state.sideToMove == side.opponent
            && state.legalMoves.contains { state.applying($0).position == boardPosition }
        return isEarlyReply ? nil : .boardMismatch
    }

    private func mayMove(_ side: PieceColor) -> Bool {
        switch clock.phase {
        case .idle: true
        case .running(let running): running == side
        case .paused, .flagged: false
        }
    }

    func save(in context: ModelContext) {
        guard !isSaved, !game.plies.isEmpty else { return }
        let saved = SavedGame(id: id)
        saved.result = result
        saved.isTimeForfeit = clock.flagged != nil
        saved.timeControl = isTimed ? clock.timeControl : nil
        saved.moves = sanMoves
        saved.clocks = isTimed ? clocks : []
        saved.pgn = pgn
        saved.players = players
        context.insert(saved)
        isSaved = true
    }

    func end(in context: ModelContext) {
        save(in: context)
        reset()
    }

    func reset() {
        game.reset()
        clocks.removeAll()
        clock.reset()
        ending = nil
        stamp()
        id = UUID()
        isSaved = false
    }

    private func stamp() {
        let now = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: .now)
        tags.date = String(format: "%04d.%02d.%02d", now.year!, now.month!, now.day!)
        tags.time = String(format: "%02d:%02d:%02d", now.hour!, now.minute!, now.second!)
    }
}
