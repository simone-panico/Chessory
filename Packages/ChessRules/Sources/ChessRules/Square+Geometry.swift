import ChessnutProtocol

extension Square {
    init?(algebraic: some StringProtocol) {
        guard algebraic.count == 2,
              let fileValue = algebraic.first?.asciiValue,
              let file = File(rawValue: Int(fileValue) - 97),
              let rankValue = algebraic.last?.wholeNumberValue,
              let rank = Rank(rawValue: rankValue) else { return nil }
        self.init(file: file, rank: rank)
    }

    func offset(_ files: Int, _ ranks: Int) -> Square? {
        guard let file = File(rawValue: self.file.rawValue + files),
              let rank = Rank(rawValue: self.rank.rawValue + ranks) else { return nil }
        return Square(file: file, rank: rank)
    }

    func neighbors(_ offsets: [(Int, Int)]) -> [Square] {
        offsets.compactMap { offset($0.0, $0.1) }
    }

    func ray(_ files: Int, _ ranks: Int) -> [Square] {
        var squares: [Square] = []
        var current = self
        while let next = current.offset(files, ranks) {
            squares.append(next)
            current = next
        }
        return squares
    }
}

enum Offsets {
    static let orthogonal = [(1, 0), (-1, 0), (0, 1), (0, -1)]
    static let diagonal = [(1, 1), (1, -1), (-1, 1), (-1, -1)]
    static let knight = [(1, 2), (2, 1), (2, -1), (1, -2), (-1, -2), (-2, -1), (-2, 1), (-1, 2)]
    static let king = orthogonal + diagonal

    static func pawnCaptures(rankStep: Int) -> [(Int, Int)] {
        [(-1, rankStep), (1, rankStep)]
    }
}
