import ChessnutProtocol
import ChessRules
import StockfishEngine

enum MoveClassifier {
    static func classify(_ ply: Game.Ply, before: EngineLine, after: EngineLine?) -> (classification: MoveClassification, loss: Double) {
        let mover = before.state.sideToMove
        let afterPoints = after?.score.expectedPoints(for: mover) ?? ply.state.result.points(for: mover)
        let loss = max(0, before.score.expectedPoints(for: mover) - afterPoints)
        return (classification(of: ply, before: before, after: after, loss: loss), loss)
    }

    private static func classification(of ply: Game.Ply, before: EngineLine, after: EngineLine?, loss: Double) -> MoveClassification {
        if before.state.legalMoves.count == 1 { return .forced }
        if OpeningBook.shared.name(of: ply.state) != nil { return .book }
        if ply.state.isCheckmate || ply.move == before.bestMove { return .best }
        guard let after else { return classification(loss: loss) }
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
            return classification(loss: loss)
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

extension GameResult {
    func points(for side: PieceColor) -> Double {
        switch self {
        case .whiteWins: side == .white ? 1 : 0
        case .blackWins: side == .black ? 1 : 0
        case .draw, .ongoing: 0.5
        }
    }
}
