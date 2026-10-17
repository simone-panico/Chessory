import SwiftData
import SwiftUI

@main
struct ChessoryApp: App {
    @State private var boardSession = BoardSession()
    @State private var recorder = GameRecorder()
    @State private var sharing = FriendSharing()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(boardSession)
                .environment(recorder)
                .environment(sharing)
        }
        .modelContainer(for: SavedGame.self)
    }
}
