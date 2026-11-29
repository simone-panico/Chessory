import ChessRules
import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(BoardSession.self) private var session
    @Environment(GameRecorder.self) private var recorder
    @Environment(FriendSharing.self) private var sharing
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Query private var games: [SavedGame]
    @AppStorage(SettingsKey.boardTheme) private var boardTheme = BoardTheme.brown
    @AppStorage(SettingsKey.shareLiveGames) private var sharesLiveGames = true
    @State private var live = LiveBroadcast()
    @State private var watchedGame: LiveSnapshot?
    @State private var gameSelection: GameSelection?
    @State private var tabBar = TabBarVisibility()
    @State private var tab = AppTab.play
    @State private var gamesTaps = 0
    @State private var isImportPresented = false

    private var selection: Binding<AppTab> {
        Binding {
            tab
        } set: { selected in
            gamesTaps = selected == .games ? gamesTaps + 1 : 0
            if gamesTaps == 10 {
                gamesTaps = 0
                isImportPresented = true
            }
            tab = selected
        }
    }

    private var syncKey: SyncKey {
        SyncKey(isActive: scenePhase == .active, status: sharing.status, games: games.map { "\($0.id) \($0.hasReview)" })
    }

    private var liveKey: LiveKey {
        LiveKey(
            playerID: sharing.status == .signedIn ? sharing.me?.id : nil,
            isEnabled: sharesLiveGames,
            moves: recorder.sanMoves,
            phase: recorder.clock.phase,
            result: recorder.result,
            players: recorder.players
        )
    }

    private var showsLiveAccessory: Bool {
        !sharing.liveGames.isEmpty && !tabBar.isHidden && (recorder.isEmpty || recorder.isOver)
    }

    var body: some View {
        TabView(selection: selection) {
            Tab("Play", systemImage: "checkerboard.rectangle", value: .play) {
                PlayView()
            }
            Tab("Games", systemImage: "clock.arrow.circlepath", value: .games) {
                GamesView(selection: $gameSelection)
            }
            Tab("Settings", systemImage: "gearshape", value: .settings) {
                SettingsView()
            }
        }
        .tabViewBottomAccessory(isEnabled: showsLiveAccessory) {
            LiveAccessory(games: sharing.liveGames) { game in
                if sizeClass == .regular {
                    tab = .games
                    Task {
                        gameSelection = .live(game)
                    }
                } else {
                    watchedGame = game
                }
            }
        }
        .sheet(item: $watchedGame) { game in
            NavigationStack {
                LiveGameView(snapshot: game)
                    .navigationDestination(for: SavedGame.self) { game in
                        GameDetailView(game: game)
                    }
            }
        }
        .environment(\.boardTheme, boardTheme)
        .environment(tabBar)
        .sheet(isPresented: $isImportPresented) {
            PGNImportSheet()
        }
        .task {
            sharing.signIn()
        }
        .task(id: syncKey) {
            if scenePhase == .active {
                await sharing.sync(games)
            }
        }
        .task(id: LiveRefreshKey(isActive: scenePhase == .active, status: sharing.status)) {
            guard scenePhase == .active else { return }
            while !Task.isCancelled {
                await sharing.refreshLiveGames()
                try? await Task.sleep(for: .seconds(20))
            }
        }
        .task(id: liveKey) {
            try? await Task.sleep(for: .milliseconds(300))
            while !Task.isCancelled, sharing.status == .signedIn, let me = sharing.me {
                let snapshot = recorder.liveSnapshot(by: me)
                let shared = sharesLiveGames ? snapshot : snapshot.idle
                live.publish(shared)
                guard !shared.isIdle, shared.result == .ongoing else { return }
                try? await Task.sleep(for: .seconds(60))
            }
        }
        .onChange(of: session.position) { _, position in
            recorder.observe(position)
        }
        .onChange(of: recorder.result) { _, result in
            if result != .ongoing {
                recorder.save(in: modelContext)
            }
        }
        .clockEffects()
    }
}

#Preview {
    ContentView()
        .environment(BoardSession())
        .environment(GameRecorder())
        .environment(FriendSharing())
        .environment(ClockSoundPlayer())
        .modelContainer(for: SavedGame.self, inMemory: true)
}

private enum AppTab {
    case play, games, settings
}

private struct SyncKey: Equatable {
    let isActive: Bool
    let status: FriendSharing.Status
    let games: [String]
}

private struct LiveRefreshKey: Equatable {
    let isActive: Bool
    let status: FriendSharing.Status
}

private struct LiveKey: Equatable {
    let playerID: String?
    let isEnabled: Bool
    let moves: [String]
    let phase: ChessClock.Phase
    let result: GameResult
    let players: GamePlayers
}
