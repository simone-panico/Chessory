import ChessnutProtocol
import ChessRules
import SwiftUI

struct PlayerAvatar: View {
    let player: Player?
    var size: CGFloat = 32
    var side: PieceColor?
    var isWinner = false

    var body: some View {
        photo
            .frame(width: size, height: size)
            .clipShape(.circle)
            .overlay(alignment: .bottomTrailing) {
                if let side {
                    Image(Piece(color: side, kind: .king).assetName)
                        .resizable()
                        .frame(width: size * 0.5, height: size * 0.5)
                        .offset(x: size * 0.12, y: size * 0.12)
                }
            }
            .overlay(alignment: .top) {
                if isWinner {
                    Image(systemName: "crown.fill")
                        .font(.system(size: size * 0.42))
                        .foregroundStyle(.yellow.gradient)
                        .shadow(color: .black.opacity(0.25), radius: 1, y: 0.5)
                        .rotationEffect(.degrees(-12))
                        .offset(y: -size * 0.4)
                }
            }
    }

    @ViewBuilder
    private var photo: some View {
        if let data = player?.photo, let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            Image(systemName: "person.crop.circle.fill")
                .resizable()
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    HStack(spacing: 24) {
        PlayerAvatar(player: nil, size: 64)
        PlayerAvatar(player: Player(id: "1", name: "Luca"), size: 64, side: .white)
        PlayerAvatar(player: nil, size: 64, side: .black, isWinner: true)
    }
}
