import SwiftUI

struct FriendGamesList: View {
    @Environment(FriendSharing.self) private var sharing
    @State private var games: [FriendGame] = []
    @State private var state = LoadState.loading

    var body: some View {
        let liveGames = sharing.liveGames
        List {
            if !liveGames.isEmpty {
                Section("Live now") {
                    ForEach(liveGames) { snapshot in
                        NavigationLink(value: snapshot) {
                            LiveGameRow(snapshot: snapshot)
                        }
                    }
                }
            }
            Section {
                ForEach(games) { friendGame in
                    NavigationLink(value: friendGame.game) {
                        SavedGameRow(game: friendGame.game, playerName: friendGame.playerName)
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
            ProgressView()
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

enum LoadState {
    case loading, loaded, accessDenied
    case failed(String)
}
