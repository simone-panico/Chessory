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
}
