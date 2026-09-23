import ChessRules
import ChessnutKit
import Foundation
import Observation

@MainActor
@Observable
final class GameRecorder {
    private(set) var game = Game()
    var tags = PGNTags(event: "Casual game", date: GameRecorder.today())

    var sanMoves: [String] { game.sanMoves }
    var result: GameResult { game.result }
    var pgn: String { game.pgn(tags: tags) }

    func observe(_ position: Position) {
        game.observe(position)
    }

    func reset() {
        game.reset()
        tags.date = Self.today()
    }

    private static func today() -> String {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        return String(format: "%04d.%02d.%02d", components.year!, components.month!, components.day!)
    }
}
