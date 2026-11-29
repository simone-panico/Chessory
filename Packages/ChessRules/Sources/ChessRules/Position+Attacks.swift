import ChessnutProtocol

extension Position {
    func isAttacked(_ square: Square, by attacker: PieceColor) -> Bool {
        contains(Piece(color: attacker, kind: .pawn), on: pawnSquares(attacking: square, by: attacker))
            || contains(Piece(color: attacker, kind: .knight), on: square.neighbors(Offsets.knight))
            || contains(Piece(color: attacker, kind: .king), on: square.neighbors(Offsets.king))
            || isAttacked(square, by: attacker, kinds: [.rook, .queen], along: Offsets.orthogonal)
            || isAttacked(square, by: attacker, kinds: [.bishop, .queen], along: Offsets.diagonal)
    }

    public func attackers(of square: Square, by attacker: PieceColor, xRay: Bool = true) -> [Square] {
        var position = self
        var attackers: [Square] = []
        while true {
            let revealed = position.directAttackers(of: square, by: attacker).filter { !attackers.contains($0) }
            guard !revealed.isEmpty else { return attackers }
            attackers += revealed
            guard xRay else { return attackers }
            for square in revealed where position[square]?.kind != .king {
                position = position.placing(nil, at: square)
            }
        }
    }

    public func defenders(of square: Square, xRay: Bool = true) -> [Square] {
        guard let piece = self[square] else { return [] }
        return attackers(of: square, by: piece.color, xRay: xRay)
    }

    private func directAttackers(of square: Square, by attacker: PieceColor) -> [Square] {
        squares(of: Piece(color: attacker, kind: .pawn), among: pawnSquares(attacking: square, by: attacker))
            + squares(of: Piece(color: attacker, kind: .knight), among: square.neighbors(Offsets.knight))
            + squares(of: Piece(color: attacker, kind: .king), among: square.neighbors(Offsets.king))
            + sliders(of: attacker, kinds: [.rook, .queen], reaching: square, along: Offsets.orthogonal)
            + sliders(of: attacker, kinds: [.bishop, .queen], reaching: square, along: Offsets.diagonal)
    }

    private func pawnSquares(attacking square: Square, by attacker: PieceColor) -> [Square] {
        square.neighbors(Offsets.pawnCaptures(rankStep: attacker == .white ? -1 : 1))
    }

    private func contains(_ piece: Piece, on squares: [Square]) -> Bool {
        squares.contains { self[$0] == piece }
    }

    private func squares(of piece: Piece, among squares: [Square]) -> [Square] {
        squares.filter { self[$0] == piece }
    }

    private func isAttacked(_ square: Square, by attacker: PieceColor, kinds: [PieceKind], along directions: [(Int, Int)]) -> Bool {
        directions.contains { direction in
            guard let blocker = square.ray(direction.0, direction.1).lazy.compactMap({ self[$0] }).first else { return false }
            return blocker.color == attacker && kinds.contains(blocker.kind)
        }
    }

    private func sliders(of attacker: PieceColor, kinds: [PieceKind], reaching square: Square, along directions: [(Int, Int)]) -> [Square] {
        directions.compactMap { direction in
            guard let blocker = square.ray(direction.0, direction.1).first(where: { self[$0] != nil }),
                  let piece = self[blocker], piece.color == attacker, kinds.contains(piece.kind) else { return nil }
            return blocker
        }
    }
}
