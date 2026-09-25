import ChessRules
import ChessnutKit
import Foundation
import Observation
import SwiftData

@MainActor
@Observable
final class GameRecorder {
    private(set) var game = Game()
    private(set) var clocks: [Duration] = []
    let clock = ChessClock()
    var tags = PGNTags(event: "Casual game", date: GameRecorder.today())
    @ObservationIgnored private var id = UUID()
    @ObservationIgnored private var isSaved = false

    var sanMoves: [String] { game.sanMoves }
    var isEmpty: Bool { game.plies.isEmpty && clock.phase == .idle }
    private var isTimed: Bool { clock.phase != .idle }

    var result: GameResult {
        if let loser = clock.flagged {
            return loser == .white ? .blackWins : .whiteWins
        }
        return game.result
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

    func save(in context: ModelContext) {
        guard !game.plies.isEmpty else { return }
        let id = id
        let existing = try? context.fetch(FetchDescriptor<SavedGame>(predicate: #Predicate { $0.id == id })).first
        let saved = existing ?? SavedGame(id: id)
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
        if !isSaved {
            save(in: context)
        }
        reset()
    }

    func reset() {
        game.reset()
        clocks.removeAll()
        clock.reset()
        tags.date = Self.today()
        id = UUID()
        isSaved = false
    }

    private static func today() -> String {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        return String(format: "%04d.%02d.%02d", components.year!, components.month!, components.day!)
    }
}
