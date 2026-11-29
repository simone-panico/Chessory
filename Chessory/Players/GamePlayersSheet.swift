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
        PlayerSlot(player: game.players[side], size: 56, side: side) {
            editing = Editing(side: side)
        }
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
