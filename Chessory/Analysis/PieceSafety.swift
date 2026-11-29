import ChessnutProtocol
import ChessRules

extension Position {
    func isSafe(_ square: Square, captured: PieceKind? = nil) -> Bool {
        guard let piece = self[square] else { return true }
        let attacking = attackers(of: square, by: piece.color.opponent).map { self[$0]!.kind }
        let directlyAttacking = attackers(of: square, by: piece.color.opponent, xRay: false).map { self[$0]!.kind }
        let defending = defenders(of: square).map { self[$0]!.kind }
        if piece.kind == .rook, captured?.value == PieceKind.knight.value, attacking.map(\.value) == [PieceKind.knight.value], !defending.isEmpty {
            return true
        }
        if directlyAttacking.contains(where: { $0.value < piece.kind.value }) {
            return false
        }
        if attacking.count <= defending.count {
            return true
        }
        if let cheapest = directlyAttacking.map(\.value).min(), piece.kind.value < cheapest, defending.contains(where: { $0.value < cheapest }) {
            return true
        }
        return defending.contains(.pawn)
    }

    func unsafePieces(of color: PieceColor, captured: PieceKind? = nil) -> [Square] {
        occupiedSquares.filter { square in
            let piece = self[square]!
            return piece.color == color && piece.kind != .pawn && piece.kind != .king
                && piece.kind.value > (captured?.value ?? 0) && !isSafe(square, captured: captured)
        }
    }

    func isTrapped(_ square: Square) -> Bool {
        guard let piece = self[square], !isSafe(square) else { return false }
        let state = GameState(position: self, sideToMove: piece.color, castlingRights: [], enPassantTarget: nil, halfmoveClock: 0, fullmoveNumber: 1)
        return state.legalMoves.filter { $0.from == square }.allSatisfy { move in
            self[move.to]?.kind != .king && !state.applying(move).position.isSafe(move.to, captured: self[move.to]?.kind)
        }
    }
}
