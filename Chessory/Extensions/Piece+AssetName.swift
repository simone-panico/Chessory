import ChessnutProtocol

extension Piece {
    var assetName: String {
        (color == .white ? "w" : "b") + fenCharacter.uppercased()
    }
}
