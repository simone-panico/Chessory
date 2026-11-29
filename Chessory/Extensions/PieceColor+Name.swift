import ChessnutProtocol

nonisolated extension PieceColor {
    var name: String {
        self == .white ? "White" : "Black"
    }
}
