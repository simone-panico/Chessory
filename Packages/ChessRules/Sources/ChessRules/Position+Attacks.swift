import ChessnutProtocol

extension Position {
    public func isAttacked(_ square: Square, by attacker: PieceColor) -> Bool {
        let pawnRankStep = attacker == .white ? -1 : 1
        return contains(Piece(color: attacker, kind: .pawn), on: square.neighbors([(-1, pawnRankStep), (1, pawnRankStep)]))
            || contains(Piece(color: attacker, kind: .knight), on: square.neighbors(Offsets.knight))
            || contains(Piece(color: attacker, kind: .king), on: square.neighbors(Offsets.king))
            || isAttacked(square, by: attacker, kinds: [.rook, .queen], along: Offsets.orthogonal)
            || isAttacked(square, by: attacker, kinds: [.bishop, .queen], along: Offsets.diagonal)
    }

    private func contains(_ piece: Piece, on squares: [Square]) -> Bool {
        squares.contains { self[$0] == piece }
    }

    private func isAttacked(_ square: Square, by attacker: PieceColor, kinds: [PieceKind], along directions: [(Int, Int)]) -> Bool {
        directions.contains { direction in
            guard let blocker = square.ray(direction.0, direction.1).lazy.compactMap({ self[$0] }).first else { return false }
            return blocker.color == attacker && kinds.contains(blocker.kind)
        }
    }
}
