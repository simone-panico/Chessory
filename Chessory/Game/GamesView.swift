import ChessnutProtocol
import ChessRules
import SwiftData
import SwiftUI

struct GamesView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(FriendSharing.self) private var sharing
    @Query(sort: \SavedGame.date, order: .reverse) private var games: [SavedGame]
    @Binding var selection: GameSelection?
    @State private var scope: GamesScope
    @State private var columnVisibility: NavigationSplitViewVisibility

    init(selection: Binding<GameSelection?>) {
        _selection = selection
        _scope = State(initialValue: selection.wrappedValue?.isLive == true ? .friends : .mine)
        _columnVisibility = State(initialValue: selection.wrappedValue == nil ? .all : .detailOnly)
    }

    var body: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            ZStack {
                switch scope {
                case .mine:
                    myGames
                case .friends:
                    FriendGamesList(selection: $selection)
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
        } detail: {
            NavigationStack {
                detail
                    .navigationDestination(for: SavedGame.self) { game in
                        GameDetailView(game: game)
                    }
            }
        }
        .ignoresSafeArea(edges: .top)
        .onChange(of: selection) { _, selection in
            columnVisibility = selection == nil ? .all : .detailOnly
            if selection?.isLive == true {
                scope = .friends
            }
        }
    }

    @ViewBuilder
    private var detail: some View {
        switch selection {
        case .game(let game):
            GameDetailView(game: game)
                .id(game.id)
        case .live(let snapshot):
            LiveGameView(snapshot: snapshot)
                .id(snapshot.id)
        case nil:
            ContentUnavailableView(
                "No game selected",
                systemImage: "checkerboard.rectangle",
                description: Text("Choose a game to review it.")
            )
        }
    }

    private var myGames: some View {
        List(selection: $selection) {
            ForEach(games) { game in
                NavigationLink(value: GameSelection.game(game)) {
                    SavedGameRow(game: game)
                }
                .contextMenu {
                    ShareLink("Share PGN", item: game.pgn)
                    Button("Delete", systemImage: "trash", role: .destructive) {
                        delete(game)
                    }
                }
            }
            .onDelete { offsets in
                for index in offsets {
                    delete(games[index])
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

    private func delete(_ game: SavedGame) {
        if selection == .game(game) {
            selection = nil
        }
        let id = game.id
        modelContext.delete(game)
        Task {
            await sharing.unpublish(id)
        }
    }
}

enum GameSelection: Hashable {
    case game(SavedGame)
    case live(LiveSnapshot)

    var isLive: Bool {
        if case .live = self { true } else { false }
    }

    private var key: AnyHashable {
        switch self {
        case .game(let game): game.id
        case .live(let snapshot): snapshot.id
        }
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.key == rhs.key
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(key)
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

    var body: some View {
        let players = game.players
        HStack(spacing: 10) {
            if !players.isEmpty {
                PlayerPairAvatars(players: players, winner: game.result.winner)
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
                Text(game.date, format: .gameDate)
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
        return game.title(for: sharing.me)
    }
}

#Preview {
    GamesView(selection: .constant(nil))
        .environment(FriendSharing())
        .modelContainer(for: SavedGame.self, inMemory: true)
}
