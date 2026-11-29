import SwiftData
import SwiftUI

@main
struct ChessoryApp: App {
    @State private var boardSession = BoardSession()
    @State private var recorder = GameRecorder()
    @State private var sharing = FriendSharing()
    @State private var sounds = ClockSoundPlayer()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(boardSession)
                .environment(recorder)
                .environment(sharing)
                .environment(sounds)
        }
        .modelContainer(for: SavedGame.self)
    }
}
