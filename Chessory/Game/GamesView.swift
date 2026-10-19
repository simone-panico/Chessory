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

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(playerName.map { "\($0) · \(game.title)" } ?? game.title)
                        .font(.headline)
                    if game.isImported {
                        Text("IMPORTED")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.quaternary, in: .capsule)
                    }
                }
                Text(game.date, format: .dateTime.day().month().year().hour().minute())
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
}

#Preview {
    GamesView()
        .environment(FriendSharing())
        .modelContainer(for: SavedGame.self, inMemory: true)
}
