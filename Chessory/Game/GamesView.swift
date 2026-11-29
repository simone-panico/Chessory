import ChessnutProtocol
import ChessRules
import SwiftData
import SwiftUI

struct GamesView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(FriendSharing.self) private var sharing
    @Query(sort: \SavedGame.date, order: .reverse) private var games: [SavedGame]
    @Binding var selection: GameSelection?
    @State private var scope: GamesScope
    @State private var isListVisible: Bool
    @State private var isImportPresented = false

    private let listWidth: CGFloat = 320

    init(selection: Binding<GameSelection?>) {
        _selection = selection
        _scope = State(initialValue: selection.wrappedValue?.isLive == true ? .friends : .mine)
        _isListVisible = State(initialValue: selection.wrappedValue == nil)
    }

    private var isSplit: Bool {
        sizeClass == .regular
    }

    var body: some View {
        NavigationStack {
            Group {
                if isSplit {
                    split
                } else {
                    list
                        .navigationTitle("Games")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .principal) {
                                scopePicker
                            }
                        }
                }
            }
            .navigationDestination(for: GameSelection.self) { selection in
                detail(for: selection)
            }
            .navigationDestination(for: SavedGame.self) { game in
                GameDetailView(game: game)
            }
        }
        .onChange(of: selection) { _, selection in
            withAnimation(.snappy) {
                isListVisible = selection == nil
            }
            if selection?.isLive == true {
                scope = .friends
            }
        }
        .sheet(isPresented: $isImportPresented) {
            PGNImportSheet()
        }
    }

    private var importButton: some View {
        Button("Import PGN", systemImage: "square.and.arrow.down") {
            isImportPresented = true
        }
    }

    private var split: some View {
        HStack(spacing: 0) {
            if isListVisible {
                list
                    .listStyle(.sidebar)
                    .frame(width: listWidth)
                    .transition(.move(edge: .leading))
            }
            Group {
                if let selection {
                    detail(for: selection)
                        .id(selection)
                } else {
                    ContentUnavailableView(
                        "No game selected",
                        systemImage: "checkerboard.rectangle",
                        description: Text("Choose a game to review it.")
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(isListVisible ? "Hide games" : "Show games", systemImage: "sidebar.leading") {
                    withAnimation(.snappy) {
                        isListVisible.toggle()
                    }
                }
            }
            if isListVisible {
                ToolbarItem(placement: .topBarLeading) {
                    scopePicker
                }
                .sharedBackgroundVisibility(.hidden)
            }
        }
    }

    private var scopePicker: some View {
        Picker("Games", selection: $scope) {
            ForEach(GamesScope.allCases) { scope in
                Text(scope.title).tag(scope)
            }
        }
        .pickerStyle(.segmented)
        .frame(width: 240)
    }

    @ViewBuilder
    private var list: some View {
        Group {
            switch scope {
            case .mine:
                myGames
            case .friends:
                FriendGamesList(selection: isSplit ? $selection : nil)
            }
        }
        .scrollEdgeEffectStyle(.soft, for: .top)
    }

    @ViewBuilder
    private func detail(for selection: GameSelection) -> some View {
        switch selection {
        case .game(let game):
            GameDetailView(game: game)
        case .live(let snapshot):
            LiveGameView(snapshot: snapshot)
        }
    }

    private var myGames: some View {
        GameSelectionList(selection: isSplit ? $selection : nil) {
            ForEach(games) { game in
                GameSelectionRow(value: .game(game), isSelectable: isSplit) {
                    SavedGameRow(game: game)
                }
                .tag(GameSelection.game(game))
                .contextMenu {
                    ShareLink("Share PGN", item: game.pgn)
                    importButton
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
                .contextMenu {
                    importButton
                }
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

struct GameSelectionList<Content: View>: View {
    let selection: Binding<GameSelection?>?
    @ViewBuilder let content: () -> Content

    var body: some View {
        if let selection {
            List(selection: selection, content: content)
        } else {
            List(content: content)
        }
    }
}

struct GameSelectionRow<Label: View>: View {
    let value: GameSelection
    let isSelectable: Bool
    @ViewBuilder let label: () -> Label

    var body: some View {
        if isSelectable {
            label()
        } else {
            NavigationLink(value: value, label: label)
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
