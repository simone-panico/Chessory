import ChessnutProtocol

extension GameState {
    public func san(for move: Move) -> String {
        let next = applying(move)
        return sanBody(for: move) + (next.isCheckmate ? "#" : next.isInCheck ? "+" : "")
    }

    public func move(san: String) -> Move? {
        let target = Self.normalized(san)
        return legalMoves.first { sanBody(for: $0) == target }
    }

    private func sanBody(for move: Move) -> String {
        let piece = position[move.from]!
        if piece.kind == .king, let castling = Castling.matching(move) {
            return castling.isKingside ? "O-O" : "O-O-O"
        }

        let isCapture = position[move.to] != nil || (piece.kind == .pawn && move.to == enPassantTarget)
        var san = ""
        if piece.kind == .pawn {
            if isCapture {
                san += "\(move.from.file)x"
            }
        } else {
            san += piece.kind.sanLetter + disambiguation(for: move, piece: piece) + (isCapture ? "x" : "")
        }
        san += "\(move.to)"
        if let promotion = move.promotion {
            san += "=" + promotion.sanLetter
        }
        return san
    }

    private func disambiguation(for move: Move, piece: Piece) -> String {
        let rivals = Square.allCases
            .filter { $0 != move.from && position[$0] == piece }
            .flatMap(moves(from:))
            .filter { $0.to == move.to && isLegal($0) }
        if rivals.isEmpty {
            return ""
        }
        if !rivals.contains(where: { $0.from.file == move.from.file }) {
            return "\(move.from.file)"
        }
        if !rivals.contains(where: { $0.from.rank == move.from.rank }) {
            return "\(move.from.rank)"
        }
        return "\(move.from)"
    }

    private static func normalized(_ san: String) -> String {
        var result = san
            .replacing("0-0-0", with: "O-O-O")
            .replacing("0-0", with: "O-O")
        while let last = result.last, "+#!?".contains(last) {
            result.removeLast()
        }
        return result
    }
}
