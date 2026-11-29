import ChessnutProtocol
import ChessRules
import SwiftUI

struct PlayerPairAvatars: View {
    let players: GamePlayers
    var winner: PieceColor?

    var body: some View {
        let front = winner ?? .black
        ZStack(alignment: .topLeading) {
            PlayerAvatar(player: players[front.opponent], size: 28)
                .opacity(winner == nil ? 1 : 0.5)
                .offset(y: 10)
            PlayerAvatar(player: players[front], size: 30, isWinner: winner != nil)
                .background {
                    Circle()
                        .fill(Color(.secondarySystemGroupedBackground))
                        .padding(-2)
                }
                .offset(x: 14, y: 8)
        }
        .frame(width: 44, height: 40, alignment: .topLeading)
    }
}
