import ChessnutProtocol

public struct Move: Hashable, Sendable {
    public let from: Square
    public let to: Square
    public let promotion: PieceKind?

    public init(from: Square, to: Square, promotion: PieceKind? = nil) {
        self.from = from
        self.to = to
        self.promotion = promotion
    }

    public init?(uci: String) {
        guard uci.count == 4 || uci.count == 5,
              let from = Square(algebraic: uci.prefix(2)),
              let to = Square(algebraic: uci.dropFirst(2).prefix(2)) else { return nil }
        var promotion: PieceKind?
        if let letter = uci.dropFirst(4).first {
            guard let kind = PieceKind(uciLetter: letter) else { return nil }
            promotion = kind
        }
        self.init(from: from, to: to, promotion: promotion)
    }

    public var uci: String {
        "\(from)\(to)\(promotion?.uciLetter ?? "")"
    }
}
