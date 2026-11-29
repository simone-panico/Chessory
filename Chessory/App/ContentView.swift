import ChessRules
import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(BoardSession.self) private var session
    @Environment(GameRecorder.self) private var recorder
    @Environment(FriendSharing.self) private var sharing
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query private var games: [SavedGame]
    @State private var sounds = ClockSoundPlayer()
    @AppStorage(SettingsKey.boardTheme) private var boardTheme = BoardTheme.brown
    @AppStorage(SettingsKey.clickSound) private var clickSound = ClickSound.tactile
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

    var body: some View {
        TabView(selection: selection) {
            Tab("Play", systemImage: "checkerboard.rectangle", value: .play) {
                PlayView()
            }
            Tab("Games", systemImage: "clock.arrow.circlepath", value: .games) {
                GamesView()
            }
            Tab("Settings", systemImage: "gearshape", value: .settings) {
                SettingsView()
            }
        }
        .environment(\.boardTheme, boardTheme)
        .environment(sounds)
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
        .onChange(of: session.position) { _, position in
            recorder.observe(position)
        }
        .onChange(of: recorder.result) { _, result in
            if result != .ongoing {
                recorder.save(in: modelContext)
            }
        }
        .onChange(of: recorder.clock.switchCount) {
            if case .running(let side) = recorder.clock.phase {
                sounds.play(.switching(side.opponent, clickSound))
            }
        }
        .onChange(of: recorder.clock.phase) { _, phase in
            switch phase {
            case .paused:
                sounds.play(.pause)
            case .flagged:
                sounds.play(.timeEnded)
                Task {
                    await session.beep()
                }
            default:
                break
            }
        }
        .onChange(of: recorder.clock.lowTimeWarning) { _, side in
            if side != nil {
                sounds.play(.lowTime)
            }
        }
        .onChange(of: recorder.clock.isRunning, initial: true) { _, isRunning in
            UIApplication.shared.isIdleTimerDisabled = isRunning
        }
    }
}

#Preview {
    ContentView()
        .environment(BoardSession())
        .environment(GameRecorder())
        .environment(FriendSharing())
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
