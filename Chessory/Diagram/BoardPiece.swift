import ChessnutKit

struct BoardPiece: Identifiable, Equatable {
    let id: Int
    let piece: Piece
    let square: Square
}

extension [BoardPiece] {
    init(_ position: Position) {
        self = position.occupiedSquares.map { BoardPiece(id: $0.rawValue, piece: position[$0]!, square: $0) }
    }

    func moved(to position: Position) -> [BoardPiece] {
        var result = filter { position[$0.square] == $0.piece }
        var leftover = filter { position[$0.square] != $0.piece }
        var nextID = (map(\.id).max() ?? -1) + 1
        let arrivals = position.occupiedSquares.filter { square in !result.contains { $0.square == square } }
        for square in arrivals {
            let piece = position[square]!
            let sameKind = leftover.filter { $0.piece == piece }
            let candidates = sameKind.isEmpty ? leftover.filter { $0.piece.color == piece.color } : sameKind
            if let match = candidates.min(by: { $0.square.distance(to: square) < $1.square.distance(to: square) }) {
                leftover.removeAll { $0.id == match.id }
                result.append(BoardPiece(id: match.id, piece: piece, square: square))
            } else {
                result.append(BoardPiece(id: nextID, piece: piece, square: square))
                nextID += 1
            }
        }
        return result
    }
}

extension Piece {
    var assetName: String {
        (color == .white ? "w" : "b") + fenCharacter.uppercased()
    }
}

private extension Square {
    func distance(to other: Square) -> Int {
        abs(file.rawValue - other.file.rawValue) + abs(rank.rawValue - other.rank.rawValue)
    }
}
