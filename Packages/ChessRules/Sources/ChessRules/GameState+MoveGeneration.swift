import ChessnutProtocol

extension GameState {
    public var legalMoves: [Move] {
        pseudoLegalMoves.filter(isLegal)
    }

    var pseudoLegalMoves: [Move] {
        Square.allCases.flatMap(moves(from:))
    }

    func moves(from square: Square) -> [Move] {
        guard let piece = position[square], piece.color == sideToMove else { return [] }
        switch piece.kind {
        case .pawn: return pawnMoves(from: square)
        case .knight: return stepMoves(from: square, offsets: Offsets.knight)
        case .bishop: return slidingMoves(from: square, directions: Offsets.diagonal)
        case .rook: return slidingMoves(from: square, directions: Offsets.orthogonal)
        case .queen: return slidingMoves(from: square, directions: Offsets.king)
        case .king: return stepMoves(from: square, offsets: Offsets.king) + castlingMoves(from: square)
        }
    }

    func isLegal(_ move: Move) -> Bool {
        let next = applying(move)
        return !next.position.isAttacked(next.position.king(of: sideToMove), by: next.sideToMove)
    }

    private func pawnMoves(from square: Square) -> [Move] {
        let direction = sideToMove == .white ? 1 : -1
        let homeRank: Rank = sideToMove == .white ? .two : .seven
        let lastRank: Rank = sideToMove == .white ? .eight : .one

        var targets: [Square] = []
        if let single = square.offset(0, direction), position[single] == nil {
            targets.append(single)
            if square.rank == homeRank, let double = square.offset(0, 2 * direction), position[double] == nil {
                targets.append(double)
            }
        }
        for capture in square.neighbors(Offsets.pawnCaptures(rankStep: direction))
        where position[capture]?.color == sideToMove.opponent || capture == enPassantTarget {
            targets.append(capture)
        }

        return targets.flatMap { target -> [Move] in
            guard target.rank == lastRank else { return [Move(from: square, to: target)] }
            return PieceKind.promotions.map { Move(from: square, to: target, promotion: $0) }
        }
    }

    private func stepMoves(from square: Square, offsets: [(Int, Int)]) -> [Move] {
        square.neighbors(offsets)
            .filter { position[$0]?.color != sideToMove }
            .map { Move(from: square, to: $0) }
    }

    private func slidingMoves(from square: Square, directions: [(Int, Int)]) -> [Move] {
        directions.flatMap { direction -> [Move] in
            var moves: [Move] = []
            for target in square.ray(direction.0, direction.1) {
                if let blocker = position[target] {
                    if blocker.color != sideToMove {
                        moves.append(Move(from: square, to: target))
                    }
                    break
                }
                moves.append(Move(from: square, to: target))
            }
            return moves
        }
    }

    private func castlingMoves(from king: Square) -> [Move] {
        let opponent = sideToMove.opponent
        guard !position.isAttacked(king, by: opponent) else { return [] }
        return Castling.all
            .filter { castling in
                castling.kingFrom == king
                    && castlingRights.contains(castling.right)
                    && castling.mustBeEmpty.allSatisfy { position[$0] == nil }
                    && castling.mustBeSafe.allSatisfy { !position.isAttacked($0, by: opponent) }
            }
            .map { Move(from: $0.kingFrom, to: $0.kingTo) }
    }
}
