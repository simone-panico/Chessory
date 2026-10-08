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
    @ObservationIgnored private let openings = OpeningBook()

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
            moves.append(review(ply, before: before, after: after))
            previous = after
        }
        let opening = game.plies.lazy.reversed().compactMap { self.openings.name(of: $0.state) }.first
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

    private func review(_ ply: Game.Ply, before: EngineLine, after: EngineLine?) -> GameReview.Move {
        let mover = before.state.sideToMove
        let afterPoints = after?.score.expectedPoints(for: mover) ?? ply.state.result.points(for: mover)
        let loss = max(0, before.score.expectedPoints(for: mover) - afterPoints)
        return GameReview.Move(
            classification: classification(of: ply, before: before, after: after, loss: loss),
            accuracy: min(100, max(0, 103.1668 * exp(-4.354 * loss) - 3.1669))
        )
    }

    private func classification(of ply: Game.Ply, before: EngineLine, after: EngineLine?, loss: Double) -> MoveClassification {
        if before.state.legalMoves.count == 1 { return .forced }
        if openings.name(of: ply.state) != nil { return .book }
        if ply.state.isCheckmate || ply.move == before.bestMove { return .best }
        guard let after else { return Self.classification(loss: loss) }
        let mover = before.state.sideToMove
        switch (before.score.relative(to: mover), after.score.relative(to: mover)) {
        case (.mate(in: let movesBefore), .mate(in: let movesAfter)):
            if movesBefore > 0, movesAfter < 0 { return .blunder }
            if movesBefore < 0, movesAfter > 0 { return .best }
            return switch movesAfter - movesBefore {
            case ..<0: .best
            case 0 where movesAfter < 0: .best
            case ..<2: .excellent
            case ..<7: .good
            default: .inaccuracy
            }
        case (.mate(in: let movesBefore), .centipawns(let centipawns)):
            guard movesBefore > 0 else { return .best }
            return switch centipawns {
            case 800...: .excellent
            case 400...: .good
            case 200...: .inaccuracy
            case 0...: .mistake
            default: .blunder
            }
        default:
            return Self.classification(loss: loss)
        }
    }

    private static func classification(loss: Double) -> MoveClassification {
        switch loss {
        case ..<0.01: .best
        case ..<0.02: .excellent
        case ..<0.05: .good
        case ..<0.10: .inaccuracy
        case ..<0.20: .mistake
        default: .blunder
        }
    }
}

private extension GameResult {
    func points(for side: PieceColor) -> Double {
        switch self {
        case .whiteWins: side == .white ? 1 : 0
        case .blackWins: side == .black ? 1 : 0
        case .draw, .ongoing: 0.5
        }
    }
}
