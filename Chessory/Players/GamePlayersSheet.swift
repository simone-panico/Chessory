import ChessnutProtocol
import ChessRules
import SwiftUI

struct GamePlayersSheet: View {
    let game: SavedGame
    @Environment(FriendSharing.self) private var sharing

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
            .navigationTitle("Players")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.height(220)])
    }

    private func slot(_ side: PieceColor) -> some View {
        PlayerSlot(player: binding(side), excluded: game.players[side.opponent], size: 56, side: side)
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
