import ChessnutProtocol

public struct CastlingRights: OptionSet, Hashable, Sendable {
    public let rawValue: UInt8

    public init(rawValue: UInt8) {
        self.rawValue = rawValue
    }

    public static let whiteKingside = CastlingRights(rawValue: 1 << 0)
    public static let whiteQueenside = CastlingRights(rawValue: 1 << 1)
    public static let blackKingside = CastlingRights(rawValue: 1 << 2)
    public static let blackQueenside = CastlingRights(rawValue: 1 << 3)
    public static let all: CastlingRights = [.whiteKingside, .whiteQueenside, .blackKingside, .blackQueenside]

    private static let fenFlags: [(CastlingRights, Character)] = [
        (.whiteKingside, "K"), (.whiteQueenside, "Q"), (.blackKingside, "k"), (.blackQueenside, "q"),
    ]

    public var fen: String {
        let flags = Self.fenFlags.filter { contains($0.0) }.map { String($0.1) }
        return flags.isEmpty ? "-" : flags.joined()
    }

    public init?(fen: some StringProtocol) {
        if fen == "-" {
            self = []
            return
        }
        var rights = CastlingRights()
        for character in fen {
            guard let flag = Self.fenFlags.first(where: { $0.1 == character }) else { return nil }
            rights.insert(flag.0)
        }
        self = rights
    }

    static func affected(by square: Square) -> CastlingRights {
        switch square {
        case .e1: [.whiteKingside, .whiteQueenside]
        case .h1: .whiteKingside
        case .a1: .whiteQueenside
        case .e8: [.blackKingside, .blackQueenside]
        case .h8: .blackKingside
        case .a8: .blackQueenside
        default: []
        }
    }
}

struct Castling: Sendable {
    let right: CastlingRights
    let kingFrom: Square
    let kingTo: Square
    let rookFrom: Square
    let rookTo: Square
    let mustBeEmpty: [Square]
    let mustBeSafe: [Square]

    var isKingside: Bool {
        kingTo.file == .g
    }

    static let all: [Castling] = [
        Castling(right: .whiteKingside, kingFrom: .e1, kingTo: .g1, rookFrom: .h1, rookTo: .f1, mustBeEmpty: [.f1, .g1], mustBeSafe: [.f1, .g1]),
        Castling(right: .whiteQueenside, kingFrom: .e1, kingTo: .c1, rookFrom: .a1, rookTo: .d1, mustBeEmpty: [.b1, .c1, .d1], mustBeSafe: [.c1, .d1]),
        Castling(right: .blackKingside, kingFrom: .e8, kingTo: .g8, rookFrom: .h8, rookTo: .f8, mustBeEmpty: [.f8, .g8], mustBeSafe: [.f8, .g8]),
        Castling(right: .blackQueenside, kingFrom: .e8, kingTo: .c8, rookFrom: .a8, rookTo: .d8, mustBeEmpty: [.b8, .c8, .d8], mustBeSafe: [.c8, .d8]),
    ]

    static func matching(_ move: Move) -> Castling? {
        all.first { $0.kingFrom == move.from && $0.kingTo == move.to }
    }
}
