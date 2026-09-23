import ChessnutProtocol

public enum GameResult: String, Sendable {
    case whiteWins = "1-0"
    case blackWins = "0-1"
    case draw = "1/2-1/2"
    case ongoing = "*"
}

extension GameState {
    public var isInCheck: Bool {
        position.isAttacked(position.king(of: sideToMove), by: sideToMove.opponent)
    }

    public var isCheckmate: Bool {
        isInCheck && legalMoves.isEmpty
    }

    public var isStalemate: Bool {
        !isInCheck && legalMoves.isEmpty
    }

    public var result: GameResult {
        guard legalMoves.isEmpty else { return .ongoing }
        guard isInCheck else { return .draw }
        return sideToMove == .white ? .blackWins : .whiteWins
    }
}
