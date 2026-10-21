import ChessnutProtocol
import ChessRules
import SwiftUI

struct GamePlayersSheet: View {
    private struct Editing: Identifiable {
        let side: PieceColor

        var id: PieceColor { side }
    }

    let game: SavedGame
    @Environment(FriendSharing.self) private var sharing
    @Environment(\.dismiss) private var dismiss
    @State private var editing: Editing?

    var body: some View {
        NavigationStack {
            HStack(alignment: .top) {
                slot(.white)
                Text(game.result.score)
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(height: 56)
                slot(.black)
            }
            .padding()
            .frame(maxHeight: .infinity)
            .toolbar {
                Button(role: .close) {
                    dismiss()
                }
            }
        }
        .presentationDetents([.height(220)])
        .sheet(item: $editing) { editing in
            PlayerPicker(selection: binding(editing.side), excluded: game.players[editing.side.opponent])
        }
    }

    private func slot(_ side: PieceColor) -> some View {
        let player = game.players[side]
        return Button {
            editing = Editing(side: side)
        } label: {
            VStack(spacing: 6) {
                if let player {
                    PlayerAvatar(player: player, size: 56, side: side)
                } else {
                    Image(systemName: "person.crop.circle.badge.plus")
                        .font(.system(size: 48))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(.tint)
                        .frame(width: 56, height: 56)
                        .overlay(alignment: .bottomTrailing) {
                            Image(Piece(color: side, kind: .king).assetName)
                                .resizable()
                                .frame(width: 28, height: 28)
                                .offset(x: 6, y: 6)
                        }
                }
                if let player {
                    Text(player.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func binding(_ side: PieceColor) -> Binding<Player?> {
        Binding {
            game.players[side]
        } set: { player in
            game.assign(player, to: side)
            Task {
                await sharing.republish(game)
            }
        }
    }
}
