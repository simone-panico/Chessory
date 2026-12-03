import ChessnutProtocol
import ChessRules
import SwiftUI

struct TVSavedGameCard: View {
    let game: SavedGame

    private var title: String {
        let players = game.players
        return players.isEmpty ? game.title : "\(players.name(of: .white)) vs \(players.name(of: .black))"
    }

    private var subtitle: String {
        [
            game.result == .ongoing ? "Unfinished" : game.result.score,
            game.timeControl?.label,
            game.date.formatted(.dateTime.day().month().year()),
        ]
        .compactMap { $0 }
        .joined(separator: " · ")
    }

    var body: some View {
        let replay = Game(san: game.moves)
        TVCard(state: replay.state, lastMove: replay.plies.last?.move, players: game.players, title: title, subtitle: subtitle) {
            EmptyView()
        }
    }
}

struct TVLiveCard: View {
    let snapshot: LiveSnapshot

    private var subtitle: String {
        [snapshot.lastMove ?? "Starting", snapshot.timeControl?.label]
            .compactMap { $0 }
            .joined(separator: " · ")
    }

    var body: some View {
        let game = Game(san: snapshot.moves)
        TVCard(state: game.state, lastMove: game.plies.last?.move, players: snapshot.players, title: snapshot.title, subtitle: subtitle) {
            TVLiveBadge()
        }
    }
}

struct TVLiveBadge: View {
    var body: some View {
        Label("LIVE", systemImage: "dot.radiowaves.left.and.right")
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(.red, in: .capsule)
    }
}

private struct TVCard<Badge: View>: View {
    private static var width: CGFloat { 360 }

    let state: GameState
    let lastMove: Move?
    let players: GamePlayers
    let title: String
    let subtitle: String
    @ViewBuilder let badge: Badge

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            BoardView(state: state, lastMove: lastMove)
                .equatable()
                .frame(width: Self.width, height: Self.width)
                .overlay(alignment: .topLeading) {
                    badge
                        .padding(14)
                }
            HStack(spacing: 16) {
                HStack(spacing: -12) {
                    avatar(.white)
                    avatar(.black)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.callout.weight(.semibold))
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 18)
            .frame(width: Self.width, alignment: .leading)
        }
    }

    @ViewBuilder
    private func avatar(_ side: PieceColor) -> some View {
        if let player = players[side] {
            PlayerAvatar(player: player, size: 44)
        } else {
            KingIcon(side: side, size: 44)
        }
    }
}
