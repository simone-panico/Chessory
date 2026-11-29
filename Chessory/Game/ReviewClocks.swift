import ChessnutProtocol
import ChessRules
import SwiftUI

struct ReviewClocks: View {
    let game: SavedGame
    let ply: Int
    let sideToMove: PieceColor

    private var players: GamePlayers {
        game.players
    }

    var body: some View {
        if players.isEmpty {
            ViewThatFits(in: .horizontal) {
                clocks(showsNames: true)
                clocks(showsNames: false)
            }
        } else {
            HStack(spacing: 12) {
                playerClock(.white)
                playerClock(.black)
            }
        }
    }

    private func clocks(showsNames: Bool) -> some View {
        HStack(spacing: 12) {
            clock(.white, showsName: showsNames)
            clock(.black, showsName: showsNames)
        }
    }

    private func clock(_ side: PieceColor, showsName: Bool) -> some View {
        HStack(spacing: 8) {
            KingIcon(side: side, size: 28)
            if showsName {
                Text(side.name)
                    .font(.subheadline.weight(.semibold))
            }
            if let remaining = remaining(for: side) {
                clockText(remaining)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(side == sideToMove ? HierarchicalShapeStyle.primary : .secondary)
        .card(isHighlighted: side == sideToMove)
    }

    private func playerClock(_ side: PieceColor) -> some View {
        HStack(spacing: 10) {
            PlayerAvatar(player: players[side], size: 28, side: side, isWinner: side == game.result.winner)
            VStack(alignment: .leading, spacing: 0) {
                Text(players.name(of: side))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                if let remaining = remaining(for: side) {
                    clockText(remaining)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 6)
        .foregroundStyle(side == sideToMove ? HierarchicalShapeStyle.primary : .secondary)
        .card(isHighlighted: side == sideToMove)
    }

    private func clockText(_ remaining: Duration) -> some View {
        Text(remaining.clockText)
            .font(.title3.weight(.semibold))
            .fontDesign(.rounded)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.5)
    }

    private func remaining(for side: PieceColor) -> Duration? {
        let clocks = game.clocks
        let index = clocks.indices.prefix(ply).last { $0.isMultiple(of: 2) == (side == .white) }
        return index.map { clocks[$0] } ?? game.timeControl?.base
    }
}
