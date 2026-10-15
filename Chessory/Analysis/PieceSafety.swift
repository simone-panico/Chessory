import ChessnutProtocol
import ChessRules

extension PieceKind {
    var value: Int {
        switch self {
        case .pawn: 1
        case .knight, .bishop: 3
        case .rook: 5
        case .queen: 9
        case .king: .max
        }
    }
}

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

extension GameState {
    func capturedSquare(by move: Move) -> Square? {
        if position[move.to] != nil {
            return move.to
        }
        guard position[move.from]?.kind == .pawn, move.to == enPassantTarget else { return nil }
        return Square(file: move.to.file, rank: move.from.rank)
    }
}
