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
    func material(of color: PieceColor) -> Int {
        pieces.compactMap { $0 }.filter { $0.color == color && $0.kind != .king }.map(\.kind.value).reduce(0, +)
    }

    func captured(_ color: PieceColor) -> [(piece: Piece, count: Int)] {
        [PieceKind.pawn, .knight, .bishop, .rook, .queen].compactMap { kind in
            let piece = Piece(color: color, kind: kind)
            let missing = Position.standard.count(of: piece) - count(of: piece)
            return missing > 0 ? (piece, missing) : nil
        }
    }

    private func count(of piece: Piece) -> Int {
        pieces.count { $0 == piece }
    }
}
