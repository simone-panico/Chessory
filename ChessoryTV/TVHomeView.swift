import SwiftData
import SwiftUI

struct TVHomeView: View {
    @Environment(FriendSharing.self) private var sharing
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \SavedGame.date, order: .reverse) private var savedGames: [SavedGame]
    @State private var friendGames: [FriendGame] = []

    private var myGames: [SavedGame] {
        #if targetEnvironment(simulator)
        if savedGames.isEmpty {
            return TVSampleGames.mine
        }
        #endif
        return savedGames
    }

    private var friendsMessage: String? {
        guard friendGames.isEmpty else { return nil }
        if sharing.status == .signedOut {
            return "Sign in to Game Center to see your friends' games."
        }
        return "Games your Game Center friends share appear here."
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if !sharing.liveGames.isEmpty {
                        TVShelf(title: "Live now") {
                            ForEach(sharing.liveGames) { snapshot in
                                NavigationLink(value: snapshot) {
                                    TVLiveCard(snapshot: snapshot)
                                }
                            }
                        }
                    }
                    TVShelf(title: "My games", emptyMessage: myGames.isEmpty ? "Games you finish on your iPhone or iPad appear here." : nil) {
                        ForEach(myGames) { game in
                            NavigationLink(value: game) {
                                TVSavedGameCard(game: game)
                            }
                        }
                    }
                    TVShelf(title: "Friends' games", emptyMessage: friendsMessage) {
                        ForEach(friendGames) { friendGame in
                            NavigationLink(value: friendGame.game) {
                                TVSavedGameCard(game: friendGame.game)
                            }
                        }
                    }
                }
            }
            .buttonStyle(.card)
            .navigationDestination(for: SavedGame.self) { game in
                TVGameView(game: game)
            }
            .navigationDestination(for: LiveSnapshot.self) { snapshot in
                TVLiveGameView(snapshot: snapshot)
            }
        }
        .task(id: RefreshKey(isActive: scenePhase == .active, status: sharing.status)) {
            guard scenePhase == .active else { return }
            await loadFriendGames()
            while !Task.isCancelled {
                await sharing.refreshLiveGames()
                try? await Task.sleep(for: .seconds(15))
            }
        }
    }

    private func loadFriendGames() async {
        #if targetEnvironment(simulator)
        if sharing.status != .signedIn {
            friendGames = TVSampleGames.friends
            return
        }
        #endif
        guard sharing.status == .signedIn else {
            friendGames = []
            return
        }
        if let games = try? await sharing.friendGames() {
            friendGames = games
        }
    }
}

private struct TVShelf<Content: View>: View {
    let title: String
    var emptyMessage: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.headline)
            if let emptyMessage {
                Text(emptyMessage)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 32)
            } else {
                ScrollView(.horizontal) {
                    LazyHStack(spacing: 48) {
                        content
                    }
                    .padding(.vertical, 40)
                }
                .scrollClipDisabled()
            }
        }
    }
}

private struct RefreshKey: Equatable {
    let isActive: Bool
    let status: FriendSharing.Status
}
