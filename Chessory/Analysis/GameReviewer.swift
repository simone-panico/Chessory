import ChessnutProtocol
import ChessRules
import Foundation
import Observation
import StockfishEngine

@Observable
final class GameReviewer {
    private static let depth = 16

    let game: Game
    private(set) var completed = 0
    private(set) var evaluations: [Double] = []
    @ObservationIgnored private let engine = Engine(threads: 2)

    init(game: Game) {
        self.game = game
    }

    var total: Int {
        game.plies.count + 1
    }

    func review() async -> GameReview? {
        var moves: [GameReview.Move] = []
        var previous = await evaluate(game.start)
        evaluations = [previous?.score.expectedPoints ?? 0.5]
        for ply in game.plies {
            let after = await evaluate(ply.state)
            guard !Task.isCancelled, let before = previous else { return nil }
            evaluations.append(after?.score.expectedPoints ?? ply.state.result.points(for: .white))
            let (classification, loss) = MoveClassifier.classify(ply, before: before, after: after)
            moves.append(GameReview.Move(classification: classification, accuracy: Self.accuracy(loss: loss)))
            previous = after
        }
        let opening = game.plies.lazy.reversed().compactMap { OpeningBook.shared.name(of: $0.state) }.first
        return GameReview(moves: moves, evaluations: evaluations, opening: opening)
    }

    private func evaluate(_ state: GameState) async -> EngineLine? {
        defer { completed += 1 }
        guard let lines = try? await engine.lines(at: state, depth: Self.depth) else { return nil }
        var line: EngineLine?
        for await next in lines {
            line = next
        }
        return line
    }

    private static func accuracy(loss: Double) -> Double {
        min(100, max(0, 103.1668 * exp(-4.354 * loss) - 3.1669))
    }
}
