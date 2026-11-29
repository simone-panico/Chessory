import ChessnutProtocol
import ChessRules
import StockfishEngine

enum MoveClassifier {
    static func reviewedMoves(in game: Game, known: [GameReview.Move?] = [], line: (GameState) -> EngineLine?) -> [GameReview.Move?] {
        var moves = known + Array(repeating: nil, count: game.plies.count - known.count)
        for index in known.count ..< game.plies.count {
            let played = game.plies[index]
            guard let before = line(index == 0 ? game.start : game.plies[index - 1].state) else { continue }
            let after = line(played.state)
            guard after.map({ $0.depth >= 12 }) ?? played.state.legalMoves.isEmpty else { continue }
            let previous = index > 0 ? moves[index - 1]?.classification : nil
            let (classification, loss) = classify(played, before: before, after: after, previous: previous)
            moves[index] = GameReview.Move(classification: classification, loss: loss)
        }
        return moves
    }

    static func classify(_ ply: Game.Ply, before: EngineLine, after: EngineLine?, previous: MoveClassification?) -> (classification: MoveClassification, loss: Double) {
        let mover = before.state.sideToMove
        let afterPoints = after?.score.expectedPoints(for: mover) ?? ply.state.result.points(for: mover)
        let loss = max(0, before.score.expectedPoints(for: mover) - afterPoints)
        return (classification(of: ply, before: before, after: after, previous: previous, loss: loss), loss)
    }

    private static func classification(of ply: Game.Ply, before: EngineLine, after: EngineLine?, previous: MoveClassification?, loss: Double) -> MoveClassification {
        if before.state.legalMoves.count == 1 { return .forced }
        if OpeningBook.shared.name(of: ply.state) != nil { return .book }
        if ply.state.isCheckmate { return .best }
        let base: MoveClassification = ply.move == before.bestMove ? .best : bucket(of: ply, before: before, after: after, loss: loss)
        switch base {
        case .inaccuracy, .mistake, .blunder:
            return isMiss(before: before, previous: previous) ? .miss : base
        case .best, .excellent:
            guard isCandidate(ply, before: before, after: after) else { return base }
            if base == .best, isBrilliant(ply, before: before) { return .brilliant }
            return isGreat(ply, before: before, after: after) ? .great : base
        default:
            return base
        }
    }

    private static func bucket(of ply: Game.Ply, before: EngineLine, after: EngineLine?, loss: Double) -> MoveClassification {
        guard let after else { return bucket(loss: loss) }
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
            return bucket(loss: loss)
        }
    }

    private static func bucket(loss: Double) -> MoveClassification {
        switch loss {
        case ..<0.01: .best
        case ..<0.02: .excellent
        case ..<0.05: .good
        case ..<0.10: .inaccuracy
        case ..<0.20: .mistake
        default: .blunder
        }
    }

    private static func isMiss(before: EngineLine, previous: MoveClassification?) -> Bool {
        guard previous == .mistake || previous == .blunder else { return false }
        return before.score.expectedPoints(for: before.state.sideToMove) >= 0.7
    }

    private static func isCandidate(_ ply: Game.Ply, before: EngineLine, after: EngineLine?) -> Bool {
        let mover = before.state.sideToMove
        let afterScore = after?.score.relative(to: mover) ?? .centipawns(0)
        let alternative = before.secondScore?.relative(to: mover) ?? afterScore
        return !alternative.isAtLeast(700) && afterScore.isAtLeast(0) && ply.move.promotion != .queen && !before.state.isInCheck
    }

    private static func isGreat(_ ply: Game.Ply, before: EngineLine, after: EngineLine?) -> Bool {
        let mover = before.state.sideToMove
        guard let second = before.secondScore else { return false }
        if case .mate(in: let moves)? = after?.score.relative(to: mover), moves > 0 { return false }
        if let captured = before.state.capturedSquare(by: ply.move), !before.state.position.isSafe(captured) { return false }
        return before.score.expectedPoints(for: mover) - second.expectedPoints(for: mover) >= 0.1
    }

    private static func isBrilliant(_ ply: Game.Ply, before: EngineLine) -> Bool {
        guard ply.move.promotion == nil else { return false }
        let mover = before.state.sideToMove
        let captured = before.state.capturedSquare(by: ply.move).map { before.state.position[$0]!.kind }
        let unsafeBefore = before.state.position.unsafePieces(of: mover)
        let unsafeAfter = ply.state.position.unsafePieces(of: mover, captured: captured)
        if !ply.state.isInCheck, unsafeAfter.count < unsafeBefore.count { return false }
        if unsafeAfter.allSatisfy({ capturingLeavesCounterThreat(on: $0, in: ply.state) }) { return false }
        let trappedBefore = unsafeBefore.filter { before.state.position.isTrapped($0) }
        let trappedAfter = unsafeAfter.filter { ply.state.position.isTrapped($0) }
        return trappedAfter.count < unsafeAfter.count && !trappedBefore.contains(ply.move.from) && trappedAfter.count >= trappedBefore.count
    }

    private static func capturingLeavesCounterThreat(on square: Square, in state: GameState) -> Bool {
        let threatened = state.position[square]!.kind.value
        return state.legalMoves.filter { $0.to == square }.allSatisfy { capture in
            let next = state.applying(capture)
            let hanging = next.position.unsafePieces(of: state.sideToMove).contains { $0 != square && next.position[$0]!.kind.value >= threatened }
            let matesNext = threatened < PieceKind.queen.value && next.legalMoves.contains { next.applying($0).isCheckmate }
            return hanging || matesNext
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
