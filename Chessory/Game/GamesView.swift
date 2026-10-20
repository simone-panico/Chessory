import ChessnutProtocol
import ChessRules
import SwiftData
import SwiftUI

struct GamesView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(FriendSharing.self) private var sharing
    @Query(sort: \SavedGame.date, order: .reverse) private var games: [SavedGame]
    @State private var scope = GamesScope.mine

    var body: some View {
        NavigationStack {
            ZStack {
                switch scope {
                case .mine:
                    myGames
                case .friends:
                    FriendGamesList()
                }
            }
            .scrollEdgeEffectStyle(.soft, for: .top)
            .navigationTitle("Games")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Picker("Games", selection: $scope) {
                        ForEach(GamesScope.allCases) { scope in
                            Text(scope.title).tag(scope)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 240)
                }
            }
            .navigationDestination(for: SavedGame.self) { game in
                GameDetailView(game: game)
            }
        }
    }

    private var myGames: some View {
        List {
            ForEach(games) { game in
                NavigationLink(value: game) {
                    SavedGameRow(game: game)
                }
            }
            .onDelete { offsets in
                for index in offsets {
                    let id = games[index].id
                    modelContext.delete(games[index])
                    Task {
                        await sharing.unpublish(id)
                    }
                }
            }
        }
        .overlay {
            if games.isEmpty {
                ContentUnavailableView(
                    "No games yet",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("Finished games will appear here.")
                )
            }
        }
    }
}

private enum GamesScope: CaseIterable, Identifiable {
    case mine, friends

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .mine: "Mine"
        case .friends: "Friends"
        }
    }
}

struct SavedGameRow: View {
    @Environment(FriendSharing.self) private var sharing
    let game: SavedGame
    var playerName: String?

    private static let dateFormat = Date.FormatStyle.dateTime.day().month().year().hour().minute()

    var body: some View {
        let players = game.players
        HStack(spacing: 10) {
            if !players.isEmpty {
                avatars(players)
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title(players))
                        .font(.headline)
                        .lineLimit(1)
                    if game.isImported {
                        Text("IMPORTED")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.quaternary, in: .capsule)
                    }
                }
                Text(game.date, format: Self.dateFormat)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 2) {
                if let timeControl = game.timeControl {
                    Text(timeControl.label)
                }
                Text("^[\(game.moveCount) move](inflect: true)")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
    }

    private func title(_ players: GamePlayers) -> String {
        if players.isEmpty {
            return playerName.map { "\($0) · \(game.title)" } ?? game.title
        }
        guard let me = sharing.me, let side = [PieceColor.white, .black].first(where: { players[$0]?.id == me.id }) else {
            return game.title
        }
        let opponent = players.name(of: side.opponent)
        switch game.result.winner {
        case side: return "Won vs \(opponent)"
        case side.opponent: return "Lost vs \(opponent)"
        default: return game.result == .draw ? "Draw vs \(opponent)" : "Unfinished vs \(opponent)"
        }
    }

    private func avatars(_ players: GamePlayers) -> some View {
        let winner = game.result.winner
        let front = winner ?? .black
        return ZStack(alignment: .topLeading) {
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

#Preview {
    GamesView()
        .environment(FriendSharing())
        .modelContainer(for: SavedGame.self, inMemory: true)
}
