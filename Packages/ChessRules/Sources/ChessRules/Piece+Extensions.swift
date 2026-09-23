import ChessnutProtocol

extension Piece {
    public init(color: PieceColor, kind: PieceKind) {
        switch (color, kind) {
        case (.white, .pawn): self = .whitePawn
        case (.white, .knight): self = .whiteKnight
        case (.white, .bishop): self = .whiteBishop
        case (.white, .rook): self = .whiteRook
        case (.white, .queen): self = .whiteQueen
        case (.white, .king): self = .whiteKing
        case (.black, .pawn): self = .blackPawn
        case (.black, .knight): self = .blackKnight
        case (.black, .bishop): self = .blackBishop
        case (.black, .rook): self = .blackRook
        case (.black, .queen): self = .blackQueen
        case (.black, .king): self = .blackKing
        }
    }

    public init?(fenCharacter: Character) {
        guard let piece = Piece.allCases.first(where: { $0.fenCharacter == fenCharacter }) else { return nil }
        self = piece
    }
}

extension PieceColor {
    public var opponent: PieceColor {
        self == .white ? .black : .white
    }

    var fen: String {
        self == .white ? "w" : "b"
    }

    init?(fen: some StringProtocol) {
        if fen == "w" {
            self = .white
        } else if fen == "b" {
            self = .black
        } else {
            return nil
        }
    }
}

extension PieceKind {
    static let promotions: [PieceKind] = [.queen, .rook, .bishop, .knight]

    var sanLetter: String {
        switch self {
        case .pawn: ""
        case .knight: "N"
        case .bishop: "B"
        case .rook: "R"
        case .queen: "Q"
        case .king: "K"
        }
    }

    var uciLetter: String {
        sanLetter.lowercased()
    }

    init?(uciLetter: Character) {
        guard let kind = PieceKind.promotions.first(where: { $0.uciLetter == String(uciLetter) }) else { return nil }
        self = kind
    }
}
