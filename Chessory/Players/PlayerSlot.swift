import ChessnutProtocol
import SwiftUI

struct PlayerSlot<Footer: View>: View {
    @Binding var player: Player?
    let excluded: Player?
    let size: CGFloat
    var side: PieceColor?
    @ViewBuilder let footer: () -> Footer
    @State private var isPicking = false

    var body: some View {
        Button {
            isPicking = true
        } label: {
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
        .hoverEffect(.highlight)
        .popover(isPresented: $isPicking) {
            PlayerPicker(selection: $player, excluded: excluded)
                .presentationCompactAdaptation(.sheet)
        }
    }
}

extension PlayerSlot where Footer == EmptyView {
    init(player: Binding<Player?>, excluded: Player?, size: CGFloat, side: PieceColor? = nil) {
        self.init(player: player, excluded: excluded, size: size, side: side) { EmptyView() }
    }
}
