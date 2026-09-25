import ChessRules
import ChessnutKit
import Foundation
import Observation

@MainActor
@Observable
final class GameRecorder {
    private(set) var game = Game()
    private(set) var clocks: [Duration] = []
    let clock = ChessClock()
    var tags = PGNTags(event: "Casual game", date: GameRecorder.today())

    var sanMoves: [String] { game.sanMoves }
    var isEmpty: Bool { game.plies.isEmpty && clock.phase == .idle }

    var result: GameResult {
        if let loser = clock.flagged {
            return loser == .white ? .blackWins : .whiteWins
        }
        return game.result
    }

    var pgn: String {
        var tags = tags
        if clock.phase != .idle {
            tags.timeControl = clock.timeControl.rawValue
        }
        if clock.flagged != nil {
            tags.termination = "time forfeit"
        }
        return game.pgn(tags: tags, result: result, clocks: clock.phase == .idle ? [] : clocks)
    }

    func observe(_ position: Position) {
        guard clock.flagged == nil else {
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
        if game.result != .ongoing {
            clock.pause()
        }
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

    func reset() {
        game.reset()
        clocks.removeAll()
        clock.reset()
        tags.date = Self.today()
    }

    private static func today() -> String {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        return String(format: "%04d.%02d.%02d", components.year!, components.month!, components.day!)
    }
}
