import ChessnutProtocol

extension Position {
    func moving(_ from: Square, to: Square) -> Position {
        var pieces = self.pieces
        pieces[to.rawValue] = pieces[from.rawValue]
        pieces[from.rawValue] = nil
        return Position(pieces: pieces)
    }

    public func placing(_ piece: Piece?, at square: Square) -> Position {
        var pieces = self.pieces
        pieces[square.rawValue] = piece
        return Position(pieces: pieces)
    }

    public func king(of color: PieceColor) -> Square {
        let king = Piece(color: color, kind: .king)
        return Square.allCases.first { self[$0] == king }!
    }
}
