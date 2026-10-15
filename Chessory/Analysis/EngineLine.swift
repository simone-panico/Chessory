import ChessRules
import ChessnutProtocol
import Foundation
import StockfishEngine

nonisolated struct EngineLine: Sendable {
    let state: GameState
    let depth: Int
    let score: Evaluation.Score
    let plies: [Game.Ply]
    private(set) var secondScore: Evaluation.Score?

    init?(_ evaluation: Evaluation, at state: GameState) {
        var line = Game(start: state)
        for uci in evaluation.principalVariation.prefix(8) {
            guard let move = line.state.legalMoves.first(where: { $0.uci == uci }) else { break }
            line.play(move)
        }
        guard !line.plies.isEmpty else { return nil }
        self.state = state
        depth = evaluation.depth
        score = evaluation.score.relative(to: state.sideToMove)
        plies = line.plies
    }

    var bestMove: Move {
        plies[0].move
    }

    func adding(secondLine evaluation: Evaluation) -> EngineLine? {
        guard evaluation.depth == depth else { return nil }
        var line = self
        line.secondScore = evaluation.score.relative(to: state.sideToMove)
        return line
    }
}

nonisolated extension Evaluation.Score {
    var text: String {
        switch self {
        case .centipawns(let value):
            (Double(value) / 100).formatted(.number.precision(.fractionLength(2)).sign(strategy: .always(includingZero: false)))
        case .mate(in: let moves):
            "#\(moves)"
        }
    }

    var winChance: Double {
        switch self {
        case .centipawns(let value): 2 / (1 + exp(-0.00368208 * Double(value))) - 1
        case .mate(in: let moves): moves > 0 ? 1 : -1
        }
    }

    var expectedPoints: Double {
        (winChance + 1) / 2
    }

    func expectedPoints(for side: PieceColor) -> Double {
        side == .white ? expectedPoints : 1 - expectedPoints
    }

    func relative(to side: PieceColor) -> Self {
        side == .white ? self : flipped
    }

    func isAtLeast(_ centipawns: Int) -> Bool {
        switch self {
        case .centipawns(let value): value >= centipawns
        case .mate(in: let moves): moves > 0
        }
    }

    private var flipped: Self {
        switch self {
        case .centipawns(let value): .centipawns(-value)
        case .mate(in: let moves): .mate(in: -moves)
        }
    }
}
