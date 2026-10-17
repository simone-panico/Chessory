import ChessRules
import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(BoardSession.self) private var session
    @Environment(GameRecorder.self) private var recorder
    @Environment(FriendSharing.self) private var sharing
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<SavedGame> { !$0.isPublished }) private var unpublished: [SavedGame]
    @State private var sounds = ClockSoundPlayer()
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

    private var pendingIDs: [UUID] {
        sharing.status == .signedIn ? unpublished.map(\.id) : []
    }

    var body: some View {
        TabView(selection: selection) {
            Tab("Play", systemImage: "checkerboard.rectangle", value: .play) {
                PlayView()
            }
            Tab("Games", systemImage: "clock.arrow.circlepath", value: .games) {
                GamesView()
            }
        }
        .sheet(isPresented: $isImportPresented) {
            PGNImportSheet()
        }
        .task {
            sharing.signIn()
        }
        .task(id: pendingIDs) {
            await sharing.publish(unpublished)
        }
        .onChange(of: session.position) { _, position in
            recorder.observe(position)
        }
        .onChange(of: recorder.result) { _, result in
            if result != .ongoing {
                recorder.save(in: modelContext)
            }
        }
        .onChange(of: recorder.clock.phase) { old, new in
            switch (old, new) {
            case (.paused, .running):
                break
            case (_, .running(let side)):
                sounds.play(.switching(side.opponent))
            case (_, .paused):
                sounds.play(.pause)
            case (_, .flagged):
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
    case play, games
}
