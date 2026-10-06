import SwiftData
import SwiftUI

@main
struct ChessoryApp: App {
    @State private var boardSession = BoardSession()
    @State private var recorder = GameRecorder()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(boardSession)
                .environment(recorder)
        }
        .modelContainer(for: SavedGame.self)
    }
}
