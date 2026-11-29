import SwiftUI

struct FriendGamesList: View {
    @Environment(FriendSharing.self) private var sharing
    let selection: Binding<GameSelection?>?
    @State private var games: [FriendGame] = []
    @State private var state = LoadState.loading
    @State private var isSlow = false

    private var isWaiting: Bool {
        if sharing.status == .signingIn { return true }
        if case .loading = state { return true }
        return false
    }

    var body: some View {
        let liveGames = sharing.liveGames
        GameSelectionList(selection: selection) {
            if !liveGames.isEmpty {
                Section("Live now") {
                    ForEach(liveGames) { snapshot in
                        GameSelectionRow(value: .live(snapshot), isSelectable: selection != nil) {
                            LiveGameRow(snapshot: snapshot)
                        }
                        .tag(GameSelection.live(snapshot))
                    }
                }
            }
            Section {
                ForEach(games) { friendGame in
                    GameSelectionRow(value: .game(friendGame.game), isSelectable: selection != nil) {
                        SavedGameRow(game: friendGame.game, playerName: friendGame.playerName)
                    }
                    .tag(GameSelection.game(friendGame.game))
                    .contextMenu {
                        ShareLink("Share PGN", item: friendGame.game.pgn)
                    }
                }
            }
        }
        .overlay {
            if games.isEmpty, liveGames.isEmpty {
                placeholder
            }
        }
        .task(id: sharing.status) {
            await sharing.refreshLiveGames()
            await load()
        }
        .task(id: isWaiting) {
            isSlow = false
            guard isWaiting else { return }
            try? await Task.sleep(for: .seconds(10))
            isSlow = !Task.isCancelled
        }
        .refreshable {
            await load()
            await sharing.refreshLiveGames()
        }
    }

    @ViewBuilder
    private var placeholder: some View {
        switch (sharing.status, state) {
        case (.signedOut, _):
            ContentUnavailableView(
                "Game Center needed",
                systemImage: "person.crop.circle.badge.exclamationmark",
                description: Text("Sign in to Game Center in Settings to see your friends' games.")
            )
        case (.signingIn, _), (_, .loading):
            if isSlow {
                ContentUnavailableView(
                    "Game Center isn't responding",
                    systemImage: "wifi.exclamationmark",
                    description: Text("Check your connection and your Game Center sign in, then try again later.")
                )
            } else {
                ProgressView()
            }
        case (_, .accessDenied):
            ContentUnavailableView(
                "No access to friends",
                systemImage: "person.2.slash",
                description: Text("Allow Chessory to see your Game Center friends in Settings.")
            )
        case (_, .failed(let message)):
            ContentUnavailableView(
                "Couldn't load games",
                systemImage: "exclamationmark.icloud",
                description: Text(message)
            )
        case (_, .loaded):
            ContentUnavailableView(
                "No friend games yet",
                systemImage: "person.2",
                description: Text("Games your friends play will appear here.")
            )
        }
    }

    private func load() async {
        guard sharing.status == .signedIn else {
            games = []
            state = .loading
            return
        }
        do {
            let loaded = try await sharing.friendGames()
            guard !Task.isCancelled else { return }
            games = loaded
            state = .loaded
        } catch FriendSharing.FriendsError.accessDenied {
            games = []
            state = .accessDenied
        } catch {
            guard !Task.isCancelled else { return }
            state = .failed(error.localizedDescription)
        }
    }
}
