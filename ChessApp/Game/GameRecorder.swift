import ChessRules
import ChessnutKit
import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class GameRecorder {
    private enum Ending {
        case resigned(PieceColor)
        case drawAgreed
    }

    private(set) var game = Game()
    private(set) var clocks: [Duration] = []
    let clock = ChessClock()
    var tags = PGNTags(event: "Casual game", date: GameRecorder.today())
    @ObservationIgnored private var id = UUID()
    @ObservationIgnored private var isSaved = false
    private var ending: Ending?

    var sanMoves: [String] { game.sanMoves }
    var isEmpty: Bool { game.plies.isEmpty && clock.phase == .idle }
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

    var summary: String? {
        if let loser = clock.flagged {
            return "\(loser.opponent.name) wins on time"
        }
        switch ending {
        case .resigned(let side): return "\(side.name) resigned, \(side.opponent.name) wins"
        case .drawAgreed: return "Draw agreed"
        case nil: break
        }
        switch game.result {
        case .whiteWins: return "Checkmate, White wins"
        case .blackWins: return "Checkmate, Black wins"
        case .draw: return "Stalemate"
        case .ongoing: return nil
        }
    }

    var pgn: String {
        var tags = tags
        if isTimed {
            tags.timeControl = clock.timeControl.rawValue
        }
        if clock.flagged != nil {
            tags.termination = "time forfeit"
        }
        return game.pgn(tags: tags, result: result, clocks: isTimed ? clocks : [])
    }

    func observe(_ position: Position) {
        guard !isOver else {
            if position == game.start.position {
                reset()
            }
            return
        }
        let played = game.observe(position) != nil
        clocks.removeSubrange((game.plies.count - (played ? 1 : 0))...)
        if played {
            clocks.append(clock.remaining(for: game.state.sideToMove.opponent))
        }
        if isOver {
            clock.pause()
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

    func startClock() {
        clock.start(game.state.sideToMove)
    }

    func tap(_ side: PieceColor) {
        let wasRunning = clock.phase == .running(side)
        clock.tap(side)
        if wasRunning, game.state.sideToMove == side.opponent, !clocks.isEmpty {
            clocks[clocks.count - 1] = clock.remaining(for: side)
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
        tags.date = Self.today()
        id = UUID()
        isSaved = false
    }

    private static func today() -> String {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        return String(format: "%04d.%02d.%02d", components.year!, components.month!, components.day!)
    }
}
