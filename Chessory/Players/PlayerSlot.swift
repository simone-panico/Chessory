import ChessnutProtocol
import SwiftUI

struct PlayerSlot<Footer: View>: View {
    let player: Player?
    let size: CGFloat
    var side: PieceColor?
    let action: () -> Void
    @ViewBuilder let footer: () -> Footer

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                if let player {
                    PlayerAvatar(player: player, size: size, side: side)
                    Text(player.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                } else {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.system(size: size * 0.85))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.tint)
                        .frame(width: size, height: size)
                        .overlay(alignment: .bottomTrailing) {
                            if let side {
                                KingIcon(side: side, size: size * 0.5)
                                    .offset(x: size * 0.12, y: size * 0.12)
                            }
                        }
                }
                footer()
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}

extension PlayerSlot where Footer == EmptyView {
    init(player: Player?, size: CGFloat, side: PieceColor? = nil, action: @escaping () -> Void) {
        self.init(player: player, size: size, side: side, action: action) { EmptyView() }
    }
}
