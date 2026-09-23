import ChessnutProtocol

extension Position {
    public init?(fen placement: some StringProtocol) {
        let ranks = placement.split(separator: "/", omittingEmptySubsequences: false)
        guard ranks.count == 8 else { return nil }
        var pieces: [Piece?] = []
        for rank in ranks {
            var count = 0
            for character in rank {
                if let empty = character.wholeNumberValue, (1...8).contains(empty) {
                    pieces += [Piece?](repeating: nil, count: empty)
                    count += empty
                } else if let piece = Piece(fenCharacter: character) {
                    pieces.append(piece)
                    count += 1
                } else {
                    return nil
                }
            }
            guard count == 8 else { return nil }
        }
        self.init(pieces: pieces)
    }

    public func moving(_ from: Square, to: Square) -> Position {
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
