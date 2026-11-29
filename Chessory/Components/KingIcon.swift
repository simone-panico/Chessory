import ChessnutProtocol
import ChessRules
import SwiftUI

struct KingIcon: View {
    let side: PieceColor
    var size: CGFloat = 22

    var body: some View {
        Image(Piece(color: side, kind: .king).assetName)
            .resizable()
            .frame(width: size, height: size)
    }
}
