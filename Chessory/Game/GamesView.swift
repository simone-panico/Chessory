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
    let game: SavedGame
    var playerName: String?

    private static let dateFormat = Date.FormatStyle.dateTime.day().month().year().hour().minute()

    var body: some View {
        let players = game.players
        HStack(spacing: 12) {
            if !players.isEmpty {
                avatars(players)
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    title(players)
                    if game.isImported {
                        Text("IMPORTED")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.quaternary, in: .capsule)
                    }
                }
                Group {
                    if let status = status(players) {
                        Text("\(status) · \(game.date, format: Self.dateFormat)")
                    } else {
                        Text(game.date, format: Self.dateFormat)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            Spacer()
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

    @ViewBuilder
    private func title(_ players: GamePlayers) -> some View {
        if players.isEmpty {
            Text(playerName.map { "\($0) · \(game.title)" } ?? game.title)
                .font(.headline)
        } else if let winner = game.result.winner {
            Text("\(Text(players.name(of: winner)).fontWeight(.semibold)) \(Text("vs \(players.name(of: winner.opponent))").foregroundStyle(.secondary))")
                .lineLimit(1)
        } else {
            Text("\(players.name(of: .white)) \(Text("vs").foregroundStyle(.secondary)) \(players.name(of: .black))")
                .lineLimit(1)
        }
    }

    private func status(_ players: GamePlayers) -> String? {
        guard !players.isEmpty else { return nil }
        if game.isTimeForfeit { return "On time" }
        switch game.result {
        case .draw: return "Draw"
        case .ongoing: return "Unfinished"
        case .whiteWins, .blackWins: return nil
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
                .offset(x: 18, y: 8)
        }
        .frame(width: 48, height: 40, alignment: .topLeading)
    }
}

#Preview {
    GamesView()
        .environment(FriendSharing())
        .modelContainer(for: SavedGame.self, inMemory: true)
}
