import ChessnutProtocol

extension GameState {
    public func capturedSquare(by move: Move) -> Square? {
        if position[move.to] != nil {
            return move.to
        }
        guard position[move.from]?.kind == .pawn, move.to == enPassantTarget else { return nil }
        return Square(file: move.to.file, rank: move.from.rank)
    }

    public func applying(_ move: Move) -> GameState {
        let piece = position[move.from]!
        let captured = capturedSquare(by: move)

        var next = position.moving(move.from, to: move.to)
        if let captured, captured != move.to {
            next = next.placing(nil, at: captured)
        }
        if let promotion = move.promotion {
            next = next.placing(Piece(color: piece.color, kind: promotion), at: move.to)
        }
        if piece.kind == .king, let castling = Castling.matching(move) {
            next = next.moving(castling.rookFrom, to: castling.rookTo)
        }

        let rankDistance = move.to.rank.rawValue - move.from.rank.rawValue
        let crossedRank = Rank(rawValue: move.from.rank.rawValue + rankDistance / 2)!
        let isDoublePush = piece.kind == .pawn && abs(rankDistance) == 2

        return GameState(
            position: next,
            sideToMove: sideToMove.opponent,
            castlingRights: castlingRights
                .subtracting(.affected(by: move.from))
                .subtracting(.affected(by: move.to)),
            enPassantTarget: isDoublePush ? Square(file: move.from.file, rank: crossedRank) : nil,
            halfmoveClock: piece.kind == .pawn || captured != nil ? 0 : halfmoveClock + 1,
            fullmoveNumber: sideToMove == .black ? fullmoveNumber + 1 : fullmoveNumber
        )
    }
}
