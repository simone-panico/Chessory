import ChessnutProtocol

public struct GameState: Equatable, Sendable {
    public let position: Position
    public let sideToMove: PieceColor
    public let castlingRights: CastlingRights
    public let enPassantTarget: Square?
    public let halfmoveClock: Int
    public let fullmoveNumber: Int

    public init(
        position: Position,
        sideToMove: PieceColor,
        castlingRights: CastlingRights,
        enPassantTarget: Square?,
        halfmoveClock: Int,
        fullmoveNumber: Int
    ) {
        self.position = position
        self.sideToMove = sideToMove
        self.castlingRights = castlingRights
        self.enPassantTarget = enPassantTarget
        self.halfmoveClock = halfmoveClock
        self.fullmoveNumber = fullmoveNumber
    }

    public static let initial = GameState(
        position: .standard,
        sideToMove: .white,
        castlingRights: .all,
        enPassantTarget: nil,
        halfmoveClock: 0,
        fullmoveNumber: 1
    )

    public var fen: String {
        [
            position.fen,
            sideToMove.fen,
            castlingRights.fen,
            enPassantTarget.map { "\($0)" } ?? "-",
            String(halfmoveClock),
            String(fullmoveNumber),
        ].joined(separator: " ")
    }

    public init?(fen: String) {
        let fields = fen.split(separator: " ")
        guard fields.count == 6,
              let position = Position(fen: fields[0]),
              position.pieces.contains(.whiteKing),
              position.pieces.contains(.blackKing),
              let sideToMove = PieceColor(fen: fields[1]),
              let castlingRights = CastlingRights(fen: fields[2]),
              let halfmoveClock = Int(fields[4]),
              let fullmoveNumber = Int(fields[5]) else { return nil }
        let enPassantTarget: Square?
        if fields[3] == "-" {
            enPassantTarget = nil
        } else {
            guard let square = Square(algebraic: fields[3]) else { return nil }
            enPassantTarget = square
        }
        self.init(
            position: position,
            sideToMove: sideToMove,
            castlingRights: castlingRights,
            enPassantTarget: enPassantTarget,
            halfmoveClock: halfmoveClock,
            fullmoveNumber: fullmoveNumber
        )
    }
}
